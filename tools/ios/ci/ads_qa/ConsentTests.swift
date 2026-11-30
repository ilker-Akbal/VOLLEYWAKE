import XCTest

final class ConsentTests: XCTestCase {
    func testEEAChoice() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--eea"]
        app.launch()
        let form = app.webViews.firstMatch
        XCTAssertTrue(form.waitForExistence(timeout: 25), "The published UMP message did not appear in the isolated EEA session")
        // Select only an identified privacy choice inside this message. Never tap an ad.
        let names = ["Do not consent", "Do Not Consent", "Consent", "Accept all", "Agree"]
        let choice = form.descendants(matching: .any).matching(NSPredicate(format: "label IN[c] %@", names)).firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 10) && choice.isHittable, "No recognized privacy choice")
        choice.tap()
        let permitted = app.staticTexts["qa-status"]
        let settled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == 'permitted'"), object: permitted)
        XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 12), .completed)
    }
}
