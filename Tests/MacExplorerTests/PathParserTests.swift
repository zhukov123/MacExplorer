import XCTest
@testable import MacExplorer

final class PathParserTests: XCTestCase {
    func testParsesAbsolutePath() {
        let url = PathParser.url(fromUserInput: "/Users")

        XCTAssertEqual(url?.path, "/Users")
    }

    func testExpandsTildePath() {
        let url = PathParser.url(fromUserInput: "~/Documents")

        XCTAssertEqual(url?.path, FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Documents").path)
    }

    func testPreservesSMBURL() {
        let url = PathParser.url(fromUserInput: "smb://server/share")

        XCTAssertEqual(url?.absoluteString, "smb://server/share")
    }

    func testConvertsWindowsNetworkPathToSMBURL() {
        let url = PathParser.url(fromUserInput: #"\\server\share\folder"#)

        XCTAssertEqual(url?.absoluteString, "smb://server/share/folder")
    }

    func testRejectsBlankInput() {
        XCTAssertNil(PathParser.url(fromUserInput: "   "))
    }
}
