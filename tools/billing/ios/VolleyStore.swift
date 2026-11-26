import CryptoKit
import Foundation
import StoreKit

// Called on the engine thread. Serialize StoreKit work on the main actor and return
// owned UTF-8 buffers to C++ which queues events for Godot's main loop.
typealias Notify = @convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void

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
        emit("connection", ["state": "ready", "code": 0])
    }

    func receipt(_ result: VerificationResult<Transaction>, unfinished: Bool) -> [String: Any]? {
        guard case .verified(let tx) = result,
              tx.appBundleID == Bundle.main.bundleIdentifier,
              (Self.mode == "sandbox" && tx.environment == .sandbox) ||
              (Self.mode == "production" && tx.environment == .production),
              (permanent.contains(tx.productID) && tx.productType == .nonConsumable) ||
              (consumables.contains(tx.productID) && tx.productType == .consumable) else { return nil }
        let key = SHA256.hash(data: Data("ios:\(tx.id)".utf8)).map { String(format: "%02x", $0) }.joined()
        if unfinished { pending[key] = tx }
        return ["product_id": tx.productID, "digest": key, "quantity": tx.purchasedQuantity,
                "state": tx.revocationDate == nil ? "purchased" : "revoked",
                "verified": true, "needs_finish": unfinished]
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
            emit("purchases", ["code": 0, "source": "restore", "items": rows, "complete": true])
            if userRequested { emit("sync_end", ["code": 0]) }
        } catch {
            guard version == generation else { return }
            emit("purchases", ["code": -1, "source": "restore"])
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

    func buy(_ id: String, _ offer: String) async {
        guard !purchasing, offers[id] == offer, Self.mode == "production" || Self.mode == "sandbox" else {
            emit("flow", ["state": "failed", "code": -1]); return
        }
        purchasing = true
        defer { purchasing = false }
        let version = generation
        do {
            let app = try await AppTransaction.shared
            guard case .verified(let receipt) = app, receipt.bundleID == Bundle.main.bundleIdentifier,
                  (Self.mode == "production" && receipt.environment == .production) ||
                  (Self.mode == "sandbox" && receipt.environment == .sandbox),
                  let p = try await Product.products(for: [id]).first, quote(p) == offer,
                  version == generation else { emit("flow", ["state": "failed", "code": -1]); return }
            switch try await p.purchase() {
            case .success(let result):
                guard version == generation, let row = receipt(result, unfinished: true) else {
                    emit("flow", ["state": "failed", "code": -1]); return
                }
                emit("purchases", ["code": 0, "source": "update", "items": [row]])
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
@_cdecl("vw_store_enabled") func enabled() -> Bool { ["sandbox", "production"].contains(Store.mode) }
@_cdecl("vw_store_query") func query(_ ids: UnsafePointer<CChar>) {
    let json = String(cString: ids)
    Task { await Store.shared.query(json) }
}
@_cdecl("vw_store_restore") func restore(_ user: Bool) { Task { await Store.shared.restore(user) } }
@_cdecl("vw_store_buy") func buy(_ product: UnsafePointer<CChar>, _ quote: UnsafePointer<CChar>) {
    let id = String(cString: product), offer = String(cString: quote)
    Task { await Store.shared.buy(id, offer) }
}
@_cdecl("vw_store_finish") func finish(_ digest: UnsafePointer<CChar>) {
    let key = String(cString: digest)
    Task { await Store.shared.finish(key) }
}
@_cdecl("vw_store_stop") func stop() { Task { @MainActor in Store.shared.stop() } }
