import Foundation

struct GitService: Sendable {
    struct DirectoryMetadata: Sendable {
        let rootURL: URL
        let branch: String
        let statusByTopLevelPath: [String: String]
        let lastCommitByTopLevelPath: [String: String]
    }

    func metadata(for directoryURL: URL, items: [FileItem]) -> DirectoryMetadata? {
        guard let rootURL = repositoryRoot(containing: directoryURL) else { return nil }

        let branch = currentBranch(in: rootURL) ?? ""
        let statuses = statusByTopLevelPath(in: rootURL)
        let commits = lastCommitByTopLevelPath(in: rootURL, directoryURL: directoryURL, items: items)

        return DirectoryMetadata(
            rootURL: rootURL,
            branch: branch,
            statusByTopLevelPath: statuses,
            lastCommitByTopLevelPath: commits
        )
    }

    private func repositoryRoot(containing directoryURL: URL) -> URL? {
        guard let result = try? Shell.run("/usr/bin/git", ["-C", directoryURL.path, "rev-parse", "--show-toplevel"]),
              result.exitCode == 0 else {
            return nil
        }

        let path = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !path.isEmpty else { return nil }
        return URL(fileURLWithPath: path)
    }

    private func currentBranch(in rootURL: URL) -> String? {
        if let result = try? Shell.run("/usr/bin/git", ["-C", rootURL.path, "branch", "--show-current"]),
           result.exitCode == 0 {
            let branch = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
            if !branch.isEmpty { return branch }
        }

        guard let result = try? Shell.run("/usr/bin/git", ["-C", rootURL.path, "rev-parse", "--abbrev-ref", "HEAD"]),
              result.exitCode == 0 else {
            return nil
        }
        let branch = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
        return branch.isEmpty ? nil : branch
    }

    private func statusByTopLevelPath(in rootURL: URL) -> [String: String] {
        guard let result = try? Shell.run("/usr/bin/git", ["-C", rootURL.path, "status", "--porcelain=v1", "-z"]),
              result.exitCode == 0 else {
            return [:]
        }

        let entries = result.output.split(separator: "\0", omittingEmptySubsequences: true).map(String.init)
        var statuses: [String: String] = [:]

        for entry in entries {
            guard entry.count >= 4 else { continue }
            let statusCode = String(entry.prefix(2))
            let pathStart = entry.index(entry.startIndex, offsetBy: 3)
            let relativePath = String(entry[pathStart...])
            let topLevelPath = relativePath.split(separator: "/", maxSplits: 1).first.map(String.init) ?? relativePath
            statuses[topLevelPath] = displayStatus(for: statusCode)
        }

        return statuses
    }

    private func displayStatus(for statusCode: String) -> String {
        if statusCode == "??" { return "?" }
        if statusCode.contains("A") { return "A" }
        if statusCode.contains("D") { return "D" }
        if statusCode.contains("M") { return "M" }
        if statusCode.contains("R") { return "R" }
        if statusCode.contains("C") { return "C" }
        return statusCode.trimmingCharacters(in: .whitespaces)
    }

    private func lastCommitByTopLevelPath(in rootURL: URL, directoryURL: URL, items: [FileItem]) -> [String: String] {
        Dictionary(uniqueKeysWithValues: items.compactMap { item in
            let relativePath = item.url.pathRelative(to: rootURL)
            guard !relativePath.isEmpty,
                  let result = try? Shell.run(
                    "/usr/bin/git",
                    ["-C", rootURL.path, "log", "-1", "--format=%h %ad %s", "--date=short", "--", relativePath]
                  ),
                  result.exitCode == 0 else {
                return nil
            }

            let summary = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
            return summary.isEmpty ? nil : (item.name, summary)
        })
    }
}

private extension URL {
    func pathRelative(to rootURL: URL) -> String {
        let rootPath = rootURL.standardizedFileURL.path
        let itemPath = standardizedFileURL.path

        guard itemPath.hasPrefix(rootPath) else { return "" }

        let start = itemPath.index(itemPath.startIndex, offsetBy: rootPath.count)
        return String(itemPath[start...]).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }
}
