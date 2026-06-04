import Foundation

enum PathParser {
    static func url(fromUserInput input: String) -> URL? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if trimmed.hasPrefix("\\\\") {
            return windowsNetworkPathToSMBURL(trimmed)
        }

        if trimmed.hasPrefix("smb://") {
            return URL(string: trimmed)
        }

        let expandedPath = (trimmed as NSString).expandingTildeInPath
        return URL(fileURLWithPath: expandedPath).standardizedFileURL
    }

    private static func windowsNetworkPathToSMBURL(_ path: String) -> URL? {
        let withoutLeadingSlashes = path.drop { $0 == "\\" }
        let components = withoutLeadingSlashes
            .split(separator: "\\")
            .map(String.init)

        guard components.count >= 2 else { return nil }

        let server = components[0]
        let shareAndPath = components.dropFirst().joined(separator: "/")
        return URL(string: "smb://\(server)/\(shareAndPath)")
    }
}
