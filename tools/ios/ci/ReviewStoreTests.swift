import Foundation
import StoreKit
import StoreKitTest
import XCTest

final class ReviewStoreTests: XCTestCase {
    func testGameScreens() async throws {
        let session = try SKTestSession(configurationFileNamed: "VolleyWake")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.storefront = "USA"
        session.locale = Locale(identifier: "en_US")
        let ids = ["remove_ads", "starter_pack", "crystals_100", "crystals_550",
                   "crystals_1200", "crystals_2500", "crystals_5500", "crystals_12000"]
        let products = try await Product.products(for: ids)
        XCTAssertEqual(Set(products.map(\.id)), Set(ids))
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("volley-review")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let prices = Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0.displayPrice) })
        try JSONEncoder().encode(prices).write(to: dir.appendingPathComponent("prices"), options: .atomic)
        for _ in 0..<600 {
            if FileManager.default.fileExists(atPath: dir.appendingPathComponent("done").path) { return }
            try await Task.sleep(nanoseconds: 250_000_000)
        }
        XCTFail("The game did not present all eight StoreKit products")
    }
}
