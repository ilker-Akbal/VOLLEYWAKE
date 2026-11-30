import CryptoKit
import Foundation
import StoreKit
// Firebase is linked by the application target. The prebuilt StoreKit plugin
// uses the existing native account bridge to confirm the UID at presentation.
@_silgen_name("vw_account_info") private func accountInfoForPurchase(_ key: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?
private func matchesCurrentAccount(_ owner: String) -> Bool {
    guard !owner.isEmpty, let value = accountInfoForPurchase("uid") else { return false }
    defer { free(value) }
    return String(cString: value) == owner
}

// Called on the engine thread. Serialize StoreKit work on the main actor and return
// owned UTF-8 buffers to C++ which queues events for Godot's main loop.
typealias Notify = @convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void

// The receipt filename is a display hint only. Every grant below uses the verified
// transaction environment and an independent local profile for that environment.
private enum StoreLane {
    static let lock = NSLock()
    static var override: Int32?
    static func active() -> Int32 {
        lock.lock(); defer { lock.unlock() }
        if let override { return override }
        #if VOLLEY_XCODE_STORE
        if Store.mode == "xcode" { return 2 }
        #endif
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" ? 1 : 0
    }
    static func select(_ value: Int32) {
        lock.lock(); override = value; lock.unlock()
    }
}
@MainActor private final class Store {
    static let shared = Store()
    var notify: Notify?
    var listener: Task<Void, Never>?
    var offers = [String: String]()
    var pending = [String: Transaction]()
    var generation = 0
    var queryGeneration = 0
    var purchasing = false
    let permanent = Set(["remove_ads", "starter_pack"])
    let consumables = Set(["crystals_100", "crystals_550", "crystals_1200", "crystals_2500", "crystals_5500", "crystals_12000"])

    nonisolated static var mode: String {
        Bundle.main.object(forInfoDictionaryKey: "VolleyStoreEnvironment") as? String ?? "closed"
    }

    func emit(_ kind: String, _ payload: [String: Any]) {
        guard let notify, let bytes = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: bytes, encoding: .utf8) else { return }
        kind.withCString { name in json.withCString { notify(name, $0) } }
    }

    func start(_ callback: @escaping Notify) {
        notify = callback
        if listener == nil {
            listener = Task {
                for await result in Transaction.updates {
                    if Task.isCancelled { return }
                    if let row = receipt(result, unfinished: true) {
                        emit("purchases", ["code": 0, "source": "update", "items": [row]])
                    }
                }
            }
        }
        if Self.mode == "distribution" || Self.mode == "sandbox" {
            let version = generation
            Task {
                guard let lane = try? await verifiedAppLane(), version == generation else { return }
                updateLane(lane)
            }
        }
        emit("connection", ["state": "ready", "code": 0])
    }

    nonisolated static func lane(_ environment: AppStore.Environment) -> String? {
        if mode == "distribution" || mode == "closed" {
            if environment == .production { return "production" }
            if environment == .sandbox { return "sandbox" }
        }
        if mode == "sandbox", environment == .sandbox { return "sandbox" }
        #if VOLLEY_XCODE_STORE
        if mode == "xcode", environment == .xcode { return "xcode" }
        #endif
        return nil
    }

    private func verifiedAppLane() async throws -> String? {
        let app = try await AppTransaction.shared
        guard case .verified(let signed) = app, signed.bundleID == Bundle.main.bundleIdentifier
        else { return nil }
        return Self.lane(signed.environment)
    }

    private func updateLane(_ lane: String) {
        let next: Int32 = lane == "sandbox" ? 1 : 0
        if StoreLane.active() != next {
            StoreLane.select(next)
            emit("profile_changed", [:])
        }
    }

    func receipt(_ result: VerificationResult<Transaction>, unfinished: Bool) -> [String: Any]? {
        guard case .verified(let tx) = result,
              tx.appBundleID == Bundle.main.bundleIdentifier,
              let lane = Self.lane(tx.environment),
              (permanent.contains(tx.productID) && tx.productType == .nonConsumable) ||
              (consumables.contains(tx.productID) && tx.productType == .consumable) else { return nil }
        let identity = lane == "production" ? "ios:\(tx.id)" : "ios:\(lane):\(tx.id)"
        let key = SHA256.hash(data: Data(identity.utf8)).map { String(format: "%02x", $0) }.joined()
        if unfinished { pending[key] = tx }
        return ["product_id": tx.productID, "digest": key, "quantity": tx.purchasedQuantity,
                "account_bound": tx.appAccountToken != nil, "state": tx.revocationDate == nil ? "purchased" : "revoked",
                "verified": true, "evidence": result.jwsRepresentation, "environment": lane, "needs_finish": unfinished]
    }

    func restore(_ userRequested: Bool) async {
        let version = generation
        do {
            if userRequested { try await AppStore.sync() }
            var rows = [[String: Any]]()
            for await value in Transaction.unfinished {
                guard version == generation else { return }
                if let row = receipt(value, unfinished: true) { rows.append(row) }
            }
            for await value in Transaction.currentEntitlements {
                guard version == generation else { return }
                if let row = receipt(value, unfinished: false) { rows.append(row) }
            }
            // currentEntitlements omits revoked purchases. Read signed history for
            // permanent products so a refund while the app was closed is recovered.
            for id in permanent {
                if let latest = await Transaction.latest(for: id), case .verified(let tx) = latest,
                   tx.revocationDate != nil, let row = receipt(latest, unfinished: false) {
                    rows.append(row)
                }
            }
            guard version == generation else { return }
            var switched = false
            if userRequested {
                let lanes = Set(rows.compactMap { $0["environment"] as? String })
                if lanes.count == 1, let name = lanes.first {
                    let value: Int32 = name == "sandbox" ? 1 : (name == "xcode" ? 2 : 0)
                    switched = StoreLane.active() != value
                    StoreLane.select(value)
                }
            }
            emit("purchases", ["code": 0, "source": "restore", "requested": userRequested, "items": rows, "complete": true])
            if userRequested { emit("sync_end", ["code": 0]) }
            if switched { emit("profile_changed", [:]) }
        } catch {
            guard version == generation else { return }
            emit("purchases", ["code": -1, "source": "restore", "requested": userRequested])
            if userRequested { emit("sync_end", ["code": -1]) }
        }
    }

    func quote(_ p: Product) -> String {
        "\(p.id)|\(p.priceFormatStyle.currencyCode)|\(p.price)"
    }

    func query(_ json: String) async {
        queryGeneration += 1
        let version = queryGeneration
        offers.removeAll()
        do {
            let ids = try JSONDecoder().decode([String].self, from: Data(json.utf8))
            let products = try await Product.products(for: ids)
            guard version == queryGeneration else { return }
            var rows = [[String: Any]]()
            for p in products where p.price > 0 {
                guard (permanent.contains(p.id) && p.type == .nonConsumable) ||
                      (consumables.contains(p.id) && p.type == .consumable) else { continue }
                let offer = quote(p)
                offers[p.id] = offer
                rows.append(["id": p.id, "price": p.displayPrice, "currency": p.priceFormatStyle.currencyCode,
                             "price_micros": NSDecimalNumber(decimal: p.price * 1_000_000).int64Value, "quote": offer])
            }
            emit("products", ["code": 0, "items": rows])
        } catch { if version == queryGeneration { emit("products", ["code": -1, "items": []]) } }
    }

    func buy(_ id: String, _ offer: String, owner: String, token: String, authorizedLane: String) async {
        guard !purchasing, offers[id] == offer, enabled() else {
            emit("flow", ["state": "failed", "code": -1]); return
        }
        purchasing = true
        defer { purchasing = false }
        let version = generation
        do {
            guard let p = try await Product.products(for: [id]).first, quote(p) == offer,
                  version == generation else { emit("flow", ["state": "failed", "code": -1]); return }
            var options = Set<Product.PurchaseOption>()
            if Self.mode != "xcode" {
                guard let uuid = UUID(uuidString: token), matchesCurrentAccount(owner) else {
                    emit("flow", ["state": "failed", "code": -1]); return
                }
                guard let lane = try await verifiedAppLane(), generation == version,
                      matchesCurrentAccount(owner) else {
                    emit("flow", ["state": "failed", "code": -1]); return
                }
                let sandboxOnly = Bundle.main.object(forInfoDictionaryKey: "VolleySandboxCheckoutOnly") as? Bool ?? true
                guard lane == authorizedLane, !sandboxOnly || lane == "sandbox" else {
                    updateLane(lane)
                    emit("flow", ["state": "failed", "code": -1]); return
                }
                options.insert(.appAccountToken(uuid))
            }
            switch try await p.purchase(options: options) {
            case .success(let result):
                guard version == generation, let row = receipt(result, unfinished: true) else {
                    emit("flow", ["state": "failed", "code": -1]); return
                }
                let lane: Int32 = row["environment"] as? String == "sandbox" ? 1 : (row["environment"] as? String == "xcode" ? 2 : 0)
                let switched = lane != StoreLane.active()
                StoreLane.select(lane)
                emit("purchases", ["code": 0, "source": "update", "items": [row]])
                if switched { emit("profile_changed", [:]) }
            case .pending:
                emit("purchases", ["code": 0, "source": "update", "items": [["product_id": id, "state": "pending"]]])
            case .userCancelled: emit("flow", ["state": "cancelled", "code": 1])
            @unknown default: emit("flow", ["state": "failed", "code": -1])
            }
        } catch { emit("flow", ["state": "failed", "code": -1]) }
    }

    func finish(_ digest: String) async {
        guard let tx = pending.removeValue(forKey: digest) else {
            emit("final", ["digest": digest, "code": -1]); return
        }
        await tx.finish()
        emit("final", ["digest": digest, "code": 0])
    }

    func stop() {
        generation += 1
        queryGeneration += 1
        listener?.cancel()
        listener = nil
        notify = nil
        pending.removeAll()
        offers.removeAll()
    }
}

@_cdecl("vw_store_start") func start(_ notify: @escaping Notify) { Task { @MainActor in Store.shared.start(notify) } }
@_cdecl("vw_store_profile_lane") func profileLane() -> Int32 { StoreLane.active() }
@_cdecl("vw_store_enabled") func enabled() -> Bool {
    #if VOLLEY_XCODE_STORE
    if Store.mode == "xcode" { return true }
    #endif
    return ["sandbox", "distribution"].contains(Store.mode)
}
@_cdecl("vw_store_query") func query(_ ids: UnsafePointer<CChar>) {
    let json = String(cString: ids)
    Task { await Store.shared.query(json) }
}
@_cdecl("vw_store_restore") func restore(_ user: Bool) { Task { await Store.shared.restore(user) } }
@_cdecl("vw_store_buy") func buy(_ product: UnsafePointer<CChar>, _ quote: UnsafePointer<CChar>, _ uid: UnsafePointer<CChar>, _ token: UnsafePointer<CChar>, _ lane: UnsafePointer<CChar>) {
    let id = String(cString: product), offer = String(cString: quote)
    let owner = String(cString: uid), accountToken = String(cString: token)
    let authorizedLane = String(cString: lane)
    Task { await Store.shared.buy(id, offer, owner: owner, token: accountToken, authorizedLane: authorizedLane) }
}
@_cdecl("vw_store_finish") func finish(_ digest: UnsafePointer<CChar>) {
    let key = String(cString: digest)
    Task { await Store.shared.finish(key) }
}
@_cdecl("vw_store_stop") func stop() { Task { @MainActor in Store.shared.stop() } }
