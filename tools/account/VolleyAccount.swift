import UIKit
import AuthenticationServices
import CryptoKit
import Security
import FirebaseCore
import FirebaseAuth
import GoogleSignIn

typealias AccountCallback = @convention(c) (UnsafePointer<CChar>?, UnsafePointer<CChar>?) -> Void

@MainActor private final class Account: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    static let shared = Account()
    var callback: AccountCallback?
    var nonce: String?
    var deleting = false
    var switching = false
    var expectedUID: String?
    var provider = ""
    var listener: NSObjectProtocol?
    func observe() {
        guard listener == nil else { return }
        listener = Auth.auth().addStateDidChangeListener { _, user in
            Task { @MainActor in
                self.emit("identity_changed")
                if let user {
                    try? await user.reload()
                    if Auth.auth().currentUser?.uid == user.uid { self.emit("identity_changed") }
                }
            }
        }
    }
    var deletingUID: String?
    var controller: ASAuthorizationController?
    var window: UIWindow? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first(where: \.isKeyWindow)
    }
    override init() {
        super.init()
        guard let path = Bundle.main.path(forResource:"GoogleService-Info",ofType:"plist"),
              let options = FirebaseOptions(contentsOfFile:path), options.bundleID == Bundle.main.bundleIdentifier else { return }
        if FirebaseApp.app() == nil { FirebaseApp.configure(options:options) }
        if let client=options.clientID { GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID:client) }
        if let delegate = NSClassFromString("GDTApplicationDelegate") as? NSObject.Type, delegate.responds(to:NSSelectorFromString("addService:")) {
            _ = delegate.perform(NSSelectorFromString("addService:"),with:self)
        }
    }
    @objc(scene:openURLContexts:) func scene(_ scene:UIScene, open contexts:Set<UIOpenURLContext>) {
        for context in contexts { _ = GIDSignIn.sharedInstance.handle(context.url) }
    }
    @objc(application:openURL:options:) func application(_ app:UIApplication, open url:URL, options:[UIApplication.OpenURLOptionsKey:Any]) -> Bool {
        GIDSignIn.sharedInstance.handle(url)
    }
    func emit(_ kind:String,_ value:String="") { kind.withCString { k in value.withCString { callback?(k,$0) } } }
    func failure(_ error:Error) {
        let failure = error as NSError
        if [17012,17025,17007].contains(failure.code), !deleting, !switching {
            emit("provider_conflict",provider)
        } else if failure.domain == kGIDSignInErrorDomain && failure.code == -5 {
            emit("error","account_cancelled")
        } else {
            emit("error","account_unavailable")
        }
    }
    var cloudEnabled:Bool { Bundle.main.object(forInfoDictionaryKey:"VolleyCloudTransactionsEnabled") as? Bool == true }
    func finishDeletion(_ user:FirebaseAuth.User) async throws {
        deletingUID = user.uid
        emit("delete_ready",user.uid)
    }
    func finish(_ credential:AuthCredential,code:String?=nil) async throws {
        let auth=Auth.auth()
        guard auth.currentUser?.uid == expectedUID else { emit("error","account_conflict"); return }
        if deleting, let user=auth.currentUser {
            _ = try await user.reauthenticate(with:credential)
            if let code { try await auth.revokeToken(withAuthorizationCode:code) }
            try await finishDeletion(user)
            return
        }
        let result: FirebaseAuth.User
        if let current = auth.currentUser, !switching {
            if current.providerData.contains(where: { $0.providerID == credential.provider }) {
                result = try await current.reauthenticate(with: credential).user
            } else {
                result = try await current.link(with: credential).user
            }
            guard result.uid == expectedUID else { emit("error","account_conflict"); return }
        } else {
            result = try await auth.signIn(with: credential).user
        }
        try await result.reload()
        guard let active = auth.currentUser, active.uid == result.uid, !active.isAnonymous,
              active.providerData.contains(where: { $0.providerID == credential.provider }) else {
            emit("error","account_unavailable"); return
        }
        emit("signed_in",active.uid)
    }
    func action(_ name:String) async {
        guard FirebaseApp.app() != nil else { emit("error","account_unavailable"); return }
        let auth=Auth.auth()
        do {
            switch name {
            case "observe": observe()
            case "store_ticket":
                guard let user = auth.currentUser else { emit("store_error"); return }
                do { emit("store_ticket", try await user.getIDToken(forcingRefresh: deletingUID == user.uid)) }
                catch { emit("store_error") }
            case "ticket":
                guard let user=auth.currentUser else { emit("error","account_unavailable"); return }
                emit("ticket",try await user.getIDToken())
            case "sign_out":
                deletingUID=nil; try auth.signOut(); GIDSignIn.sharedInstance.signOut(); emit("signed_out")
            case "delete_auth":
                guard let user=auth.currentUser, user.uid==deletingUID else { emit("error","account_unavailable"); return }
                deletingUID=nil
                try await user.delete()
                GIDSignIn.sharedInstance.signOut()
                emit("deleted")
            case "guest":
                if let user=auth.currentUser { emit("signed_in",user.uid) }
                else { let r=try await auth.signInAnonymously(); emit("signed_in",r.user.uid) }
            default:
                guard ["delete","apple","google","switch_apple","switch_google"].contains(name) else { return }
                deleting = name == "delete"
                switching = name.hasPrefix("switch_")
                expectedUID = auth.currentUser?.uid
                provider = name.hasSuffix("apple") ? "apple" : "google"
                if deleting, let user=auth.currentUser, user.isAnonymous { try await finishDeletion(user); return }
                if provider == "apple" || (deleting && auth.currentUser?.providerData.contains(where:{$0.providerID=="apple.com"}) == true) {
                    var bytes=[UInt8](repeating:0,count:32)
                    guard SecRandomCopyBytes(kSecRandomDefault,bytes.count,&bytes)==errSecSuccess, window != nil else { emit("error","account_unavailable"); return }
                    let raw=Data(bytes).base64EncodedString()
                    nonce=raw
                    let req=ASAuthorizationAppleIDProvider().createRequest()
                    req.nonce=SHA256.hash(data:Data(raw.utf8)).map {String(format:"%02x",$0)}.joined()
                    let ctrl=ASAuthorizationController(authorizationRequests:[req])
                    ctrl.delegate=self; ctrl.presentationContextProvider=self
                    controller=ctrl; ctrl.performRequests()
                } else {
                    guard var view=window?.rootViewController else { emit("error","account_unavailable"); return }
                    while let shown=view.presentedViewController { view=shown }
                    let result=try await GIDSignIn.sharedInstance.signIn(withPresenting:view)
                    guard let token=result.user.idToken?.tokenString else { emit("error","account_unavailable"); return }
                    try await finish(GoogleAuthProvider.credential(withIDToken:token,accessToken:result.user.accessToken.tokenString))
                }
            }
        } catch { failure(error) }
    }
    func presentationAnchor(for controller:ASAuthorizationController) -> ASPresentationAnchor { window ?? UIWindow() }
    func authorizationController(controller:ASAuthorizationController,didCompleteWithAuthorization authorization:ASAuthorization) {
        guard let c=authorization.credential as? ASAuthorizationAppleIDCredential, let n=nonce,
              let token=c.identityToken.flatMap({String(data:$0,encoding:.utf8)}) else { emit("error","account_unavailable"); return }
        nonce=nil; self.controller=nil
        let code=c.authorizationCode.flatMap {String(data:$0,encoding:.utf8)}
        if deleting && code==nil { emit("error","account_unavailable"); return }
        Task { do {try await finish(OAuthProvider.appleCredential(withIDToken:token,rawNonce:n,fullName:nil),code:code)} catch {failure(error)} }
    }
    func authorizationController(controller:ASAuthorizationController,didCompleteWithError error:Error) {
        nonce=nil; self.controller=nil
        emit("error",(error as NSError).code == ASAuthorizationError.canceled.rawValue ? "account_cancelled" : "account_unavailable")
    }
}
@_cdecl("vw_account_info") func accountInfo(_ key:UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>? {
    let name=String(cString:key)
    let get: @MainActor () -> String = {
        if name=="textScale" { return String(Double(UIFontMetrics.default.scaledValue(for: 20))/20.0) }
        _ = Account.shared
        guard let app=FirebaseApp.app() else {return ""}
        if name=="cloud" { return Account.shared.cloudEnabled ? "1" : "" }
        if name=="project" { return app.options.projectID ?? "" }
        if name=="providers" { return Auth.auth().currentUser?.providerData.map(\.providerID).joined(separator:",") ?? "" }
        if name=="anonymous" { return Auth.auth().currentUser?.isAnonymous == true ? "1" : "" }
        return Auth.auth().currentUser?.uid ?? ""
    }
    let value:String
    if Thread.isMainThread { value=MainActor.assumeIsolated {get()} }
    else { value=DispatchQueue.main.sync {MainActor.assumeIsolated {get()}} }
    return strdup(value)
}
@_cdecl("vw_account_command") func accountCommand(_ name:UnsafePointer<CChar>,_ cb:AccountCallback?) {
    let action=String(cString:name)
    Task { @MainActor in Account.shared.callback=cb; await Account.shared.action(action) }
}
