import XCTest
@testable import MacExplorer

final class FileOperationServiceTests: XCTestCase {
    private var temporaryDirectory: URL!

    override func setUpWithError() throws {
        temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacExplorerFileOperationTests")
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let temporaryDirectory {
            try? FileManager.default.removeItem(at: temporaryDirectory)
        }
        temporaryDirectory = nil
    }

    func testCreateFolderUsesNewFolderName() throws {
        let folderURL = try FileOperationService().createFolder(in: temporaryDirectory)

        XCTAssertEqual(folderURL.lastPathComponent, "New Folder")
        XCTAssertTrue(FileManager.default.fileExists(atPath: folderURL.path))
    }

    func testCreateFolderChoosesUniqueName() throws {
        let service = FileOperationService()

        _ = try service.createFolder(in: temporaryDirectory)
        let secondFolderURL = try service.createFolder(in: temporaryDirectory)

        XCTAssertEqual(secondFolderURL.lastPathComponent, "New Folder 2")
        XCTAssertTrue(FileManager.default.fileExists(atPath: secondFolderURL.path))
    }

    func testMoveKeepBothDoesNotOverwriteExistingItem() throws {
        let sourceDirectory = temporaryDirectory.appendingPathComponent("source")
        let destinationDirectory = temporaryDirectory.appendingPathComponent("destination")
        try FileManager.default.createDirectory(at: sourceDirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: destinationDirectory, withIntermediateDirectories: true)

        let sourceFile = sourceDirectory.appendingPathComponent("note.txt")
        let existingFile = destinationDirectory.appendingPathComponent("note.txt")
        try "new".write(to: sourceFile, atomically: true, encoding: .utf8)
        try "existing".write(to: existingFile, atomically: true, encoding: .utf8)

        try FileOperationService().move([sourceFile], to: destinationDirectory, collisionResolution: .keepBoth)

        XCTAssertEqual(try String(contentsOf: existingFile, encoding: .utf8), "existing")
        XCTAssertEqual(try String(contentsOf: destinationDirectory.appendingPathComponent("note 2.txt"), encoding: .utf8), "new")
    }

    func testMoveReplaceOverwritesExistingItem() throws {
        let sourceDirectory = temporaryDirectory.appendingPathComponent("source")
        let destinationDirectory = temporaryDirectory.appendingPathComponent("destination")
        try FileManager.default.createDirectory(at: sourceDirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: destinationDirectory, withIntermediateDirectories: true)

        let sourceFile = sourceDirectory.appendingPathComponent("note.txt")
        let existingFile = destinationDirectory.appendingPathComponent("note.txt")
        try "new".write(to: sourceFile, atomically: true, encoding: .utf8)
        try "existing".write(to: existingFile, atomically: true, encoding: .utf8)

        try FileOperationService().move([sourceFile], to: destinationDirectory, collisionResolution: .replace)

        XCTAssertEqual(try String(contentsOf: existingFile, encoding: .utf8), "new")
        XCTAssertFalse(FileManager.default.fileExists(atPath: sourceFile.path))
    }

    func testMoveToTrashRemovesOriginalItem() throws {
        let fileURL = temporaryDirectory.appendingPathComponent("trash-me.txt")
        try "temporary".write(to: fileURL, atomically: true, encoding: .utf8)

        let trashedURLs = try FileOperationService().moveToTrash([fileURL])
        defer {
            for trashedURL in trashedURLs {
                try? FileManager.default.removeItem(at: trashedURL)
            }
        }

        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
        XCTAssertFalse(trashedURLs.isEmpty)
    }
}
