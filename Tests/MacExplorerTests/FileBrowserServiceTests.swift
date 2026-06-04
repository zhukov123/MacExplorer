import XCTest
@testable import MacExplorer

final class FileBrowserServiceTests: XCTestCase {
    private var temporaryDirectory: URL!

    override func setUpWithError() throws {
        temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacExplorerTests")
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let temporaryDirectory {
            try? FileManager.default.removeItem(at: temporaryDirectory)
        }
        temporaryDirectory = nil
    }

    func testContentsAreSortedFoldersFirstThenLocalizedName() async throws {
        try createDirectory(named: "Beta")
        try createDirectory(named: "Alpha")
        try createFile(named: "beta.txt", contents: "beta")
        try createFile(named: "alpha.txt", contents: "alpha")

        let items = try await loadTemporaryDirectory()

        XCTAssertEqual(items.map(\.name), ["Alpha", "Beta", "alpha.txt", "beta.txt"])
        XCTAssertEqual(items.prefix(2).map(\.isBrowsableFolder), [true, true])
        XCTAssertEqual(items.suffix(2).map(\.isBrowsableFolder), [false, false])
    }

    func testHiddenFilesAreSkipped() async throws {
        try createFile(named: ".hidden", contents: "hidden")
        try createFile(named: "visible.txt", contents: "visible")

        let items = try await loadTemporaryDirectory()

        XCTAssertEqual(items.map(\.name), ["visible.txt"])
    }

    func testFileMetadataIncludesSizeAndType() async throws {
        try createFile(named: "note.txt", contents: "hello")

        let items = try await loadTemporaryDirectory()
        let item = try XCTUnwrap(items.first)

        XCTAssertFalse(item.isDirectory)
        XCTAssertEqual(item.fileSize, 5)
        XCTAssertFalse(item.sizeDescription.isEmpty)
        XCTAssertFalse(item.typeDescription.isEmpty)
    }

    func testAppBundleIsPackageNotBrowsableFolder() async throws {
        try createDirectory(named: "Example.app")

        let items = try await loadTemporaryDirectory()
        let item = try XCTUnwrap(items.first)

        XCTAssertTrue(item.isDirectory)
        XCTAssertTrue(item.isPackage)
        XCTAssertFalse(item.isBrowsableFolder)
    }

    private func createDirectory(named name: String) throws {
        try FileManager.default.createDirectory(
            at: temporaryDirectory.appendingPathComponent(name),
            withIntermediateDirectories: true
        )
    }

    private func createFile(named name: String, contents: String) throws {
        try contents.data(using: .utf8)?.write(to: temporaryDirectory.appendingPathComponent(name))
    }

    private func loadTemporaryDirectory() async throws -> [FileItem] {
        let url = temporaryDirectory!
        return try await MainActor.run {
            try FileBrowserService().contentsOfDirectory(at: url)
        }
    }
}
