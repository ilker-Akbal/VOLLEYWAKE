// The test project appends this file to a temporary copy of VolleyAccount.swift
// so tests exercise its real, file-private account bridge. Never part of an IPA.
import XCTest

@MainActor final class AccountLifecycleTests: XCTestCase {
    private func connect(waitForIdentity: Bool = true) async throws -> (FirebaseAuth.Auth, Account) {
        if FirebaseApp.app() == nil {
            let options = FirebaseOptions(googleAppID:"1:123456789:ios:1234567890abcdef", gcmSenderID:"123456789")
            options.apiKey = "emulator-only"
            options.projectID = "demo-volleywake"
            options.bundleID = Bundle.main.bundleIdentifier!
            FirebaseApp.configure(options:options)
        }
        let auth = Auth.auth()
        auth.useEmulator(withHost:"127.0.0.1",port:9195)
        if !waitForIdentity { return (auth, Account.shared) }
        // Firebase loads its Keychain session asynchronously at process startup.
        let initial = expectation(description:"Firebase initial auth state")
        var waiting = true
        let handle = auth.addStateDidChangeListener { _, _ in
            if waiting { waiting = false; initial.fulfill() }
        }
        await fulfillment(of:[initial],timeout:15)
        auth.removeStateDidChangeListener(handle)
        return (auth,Account.shared)
    }
    private func credential(_ provider:String, subject:String) -> AuthCredential {
        let claims = "{\"sub\":\""+subject+"\"}"
        if provider == "apple" {
            return OAuthProvider.appleCredential(withIDToken:claims,rawNonce:"local-emulator-nonce",fullName:nil)
        }
        return GoogleAuthProvider.credential(withIDToken:claims,accessToken:"local-emulator")
    }
    func testLinkAndCollision() async throws {
        let (auth, bridge) = try await connect()
        async let checkoutGuest: Void = bridge.action("guest")
        async let backupGuest: Void = bridge.action("guest")
        _ = await (checkoutGuest, backupGuest)
        let guest = try XCTUnwrap(auth.currentUser)
        XCTAssertTrue(guest.isAnonymous)
        await bridge.action("guest")
        XCTAssertEqual(auth.currentUser?.uid, guest.uid)
        let sub = UUID().uuidString
        for provider in ["apple","google"] {
            bridge.expectedUID = guest.uid
            bridge.provider = provider
            try await bridge.finish(credential(provider,subject:sub))
            XCTAssertEqual(auth.currentUser?.uid, guest.uid)
            XCTAssertTrue(auth.currentUser?.providerData.contains { $0.providerID == provider+".com" } == true)
        }
        await bridge.action("sign_out")
        await bridge.action("guest")
        let second = try XCTUnwrap(auth.currentUser)
        XCTAssertNotEqual(second.uid,guest.uid)
        bridge.expectedUID = second.uid
        do {
            try await bridge.finish(credential("apple",subject:sub))
            XCTFail("A provider linked to another UID was attached without confirmation")
        } catch {
            XCTAssertTrue([17012,17025,17007].contains((error as NSError).code))
        }
        XCTAssertEqual(auth.currentUser?.uid,second.uid)
        bridge.switching = true
        try await bridge.finish(credential("apple",subject:sub))
        XCTAssertEqual(auth.currentUser?.uid,guest.uid)
        let renewed = try await XCTUnwrap(auth.currentUser).getIDToken(forcingRefresh:true)
        XCTAssertFalse(renewed.isEmpty)
        UserDefaults.standard.set(guest.uid,forKey:"VolleyTestExpectedUID")
    }
    func testPersistedSessionAndSignOut() async throws {
        let (auth, bridge) = try await connect(waitForIdentity: false)
        // Checkout may ask for a guest before Firebase has restored the Keychain.
        await bridge.action("guest")
        let previous = try XCTUnwrap(UserDefaults.standard.string(forKey:"VolleyTestExpectedUID"))
        let restored = try XCTUnwrap(auth.currentUser)
        XCTAssertEqual(restored.uid,previous)
        try await restored.reload()
        XCTAssertEqual(Set(restored.providerData.map(\.providerID)),Set(["google.com","apple.com"]))
        let renewed = try await restored.getIDToken(forcingRefresh:true)
        XCTAssertFalse(renewed.isEmpty)
        await bridge.action("sign_out")
        XCTAssertNil(auth.currentUser)
    }
}
