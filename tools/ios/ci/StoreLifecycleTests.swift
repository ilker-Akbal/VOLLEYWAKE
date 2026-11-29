import StoreKit
import StoreKitTest
import XCTest

@available(iOS 16.0, *)
final class StoreLifecycleTests: XCTestCase {
    func testConsumableRedeliveryPermanentRestoreAndRefund() async throws {
        let config = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "VolleyWake", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: config)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        defer { session.clearTransactions() }
        let products = try await Product.products(for: ["crystals_100", "remove_ads"])
        let account = UUID()
        func buy(_ id: String) async throws -> Transaction {
            let product = try XCTUnwrap(products.first { $0.id == id })
            guard case .success(.verified(let tx)) = try await product.purchase(options: [.appAccountToken(account)]) else {
                throw NSError(domain: "StoreKitTest", code: 1)
            }
            XCTAssertEqual(tx.appAccountToken, account)
            XCTAssertEqual(tx.environment, .xcode)
            return tx
        }
        let consumable = try await buy("crystals_100")
        func unfinished() async -> Set<UInt64> {
            var ids = Set<UInt64>()
            for await case .verified(let tx) in Transaction.unfinished { ids.insert(tx.id) }
            return ids
        }
        let before = await unfinished()
        XCTAssertTrue(before.contains(consumable.id))
        // Model a restart before the durable server response and retrieve the same ID.
        let redelivered = await unfinished()
        XCTAssertTrue(redelivered.contains(consumable.id))
        await consumable.finish()
        let after = await unfinished()
        XCTAssertFalse(after.contains(consumable.id))
        let permanent = try await buy("remove_ads")
        await permanent.finish()
        try await AppStore.sync()
        var restored = false
        for await case .verified(let tx) in Transaction.currentEntitlements {
            if tx.productID == permanent.productID && tx.id == permanent.id { restored = true }
        }
        XCTAssertTrue(restored)
        let log = try XCTUnwrap(session.allTransactions().first { $0.productIdentifier == "remove_ads" })
        try session.refundTransaction(identifier: log.identifier)
        for _ in 0..<30 {
            if case .verified(let tx)? = await Transaction.latest(for: "remove_ads"), tx.revocationDate != nil {
                XCTAssertEqual(tx.id, permanent.id)
                return
            }
            try await Task.sleep(nanoseconds: 300_000_000)
        }
        XCTFail("StoreKit did not redeliver the signed refund")
    }
}
