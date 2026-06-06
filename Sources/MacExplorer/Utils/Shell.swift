import Foundation

struct Shell {
    struct Result: Sendable {
        let output: String
        let exitCode: Int32
    }

    static func run(_ executable: String, _ arguments: [String], currentDirectoryURL: URL? = nil) throws -> Result {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.currentDirectoryURL = currentDirectoryURL

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        try process.run()
        process.waitUntilExit()

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return Result(
            output: String(data: data, encoding: .utf8) ?? "",
            exitCode: process.terminationStatus
        )
    }
}
