import XCTest

@MainActor
final class MacExplorerUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLaunchShowsExplorerChromeAndAcceptsPathEntry() throws {
        let app = XCUIApplication()
        app.launch()

        let pathField = app.textFields["pathField"]
        let pathFieldExists = pathField.waitForExistence(timeout: 5)
        let sidebarExists = app.outlines["sidebarOutline"].waitForExistence(timeout: 2)
        let fileTableExists = app.tables["fileTable"].waitForExistence(timeout: 2)

        XCTAssertTrue(pathFieldExists, "Expected the editable path field to be visible.")
        XCTAssertTrue(sidebarExists, "Expected the sidebar outline to be visible.")
        XCTAssertTrue(fileTableExists, "Expected the file table to be visible.")

        pathField.click()
        pathField.typeKey("a", modifierFlags: .command)
        pathField.typeText("/Users")
        pathField.typeKey(.return, modifierFlags: [])

        let pathFieldStillExists = pathField.waitForExistence(timeout: 2)
        let pathValue = pathField.value as? String

        XCTAssertTrue(pathFieldStillExists)
        XCTAssertEqual(pathValue, "/Users")
    }
}
