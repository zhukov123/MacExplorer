import XCTest
@testable import MacExplorer

final class GitServiceTests: XCTestCase {
    private var temporaryDirectory: URL!

    override func setUpWithError() throws {
        temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacExplorerGitTests")
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let temporaryDirectory {
            try? FileManager.default.removeItem(at: temporaryDirectory)
        }
        temporaryDirectory = nil
    }

    func testDetectsBranchStatusAndLastCommit() throws {
        try runGit(["init", "-b", "main"])
        try writeFile(named: "tracked.txt", contents: "first\n")
        try runGit(["add", "tracked.txt"])
        try runGit(["-c", "user.name=Example", "-c", "user.email=example@example.com", "commit", "-m", "Initial commit"])
        try writeFile(named: "tracked.txt", contents: "changed\n")

        let item = FileItem(
            url: temporaryDirectory.appendingPathComponent("tracked.txt"),
            name: "tracked.txt",
            isDirectory: false,
            isPackage: false,
            modificationDate: nil,
            fileSize: nil,
            typeDescription: "Text"
        )

        let metadata = try XCTUnwrap(GitService().metadata(for: temporaryDirectory, items: [item]))

        XCTAssertEqual(metadata.branch, "main")
        XCTAssertEqual(metadata.statusByTopLevelPath["tracked.txt"], "M")
        XCTAssertTrue(metadata.lastCommitByTopLevelPath["tracked.txt"]?.contains("Initial commit") == true)
    }

    private func writeFile(named name: String, contents: String) throws {
        try contents.write(to: temporaryDirectory.appendingPathComponent(name), atomically: true, encoding: .utf8)
    }

    private func runGit(_ arguments: [String]) throws {
        let result = try Shell.run("/usr/bin/git", ["-C", temporaryDirectory.path] + arguments)
        XCTAssertEqual(result.exitCode, 0, result.output)
    }
}
