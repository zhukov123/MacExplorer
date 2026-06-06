import Foundation

final class FileOperationService {
    enum CollisionResolution {
        case replace
        case keepBoth
    }

    func createFolder(in directoryURL: URL) throws -> URL {
        let folderURL = availableDestinationURL(for: directoryURL.appendingPathComponent("New Folder"))
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: false)
        return folderURL
    }

    func move(_ urls: [URL], to destinationDirectory: URL, collisionResolution: CollisionResolution = .keepBoth) throws {
        for url in urls {
            let proposedDestination = destinationDirectory.appendingPathComponent(url.lastPathComponent)
            let destination: URL

            if FileManager.default.fileExists(atPath: proposedDestination.path) {
                switch collisionResolution {
                case .replace:
                    try FileManager.default.removeItem(at: proposedDestination)
                    destination = proposedDestination
                case .keepBoth:
                    destination = availableDestinationURL(for: proposedDestination)
                }
            } else {
                destination = proposedDestination
            }

            try FileManager.default.moveItem(at: url, to: destination)
        }
    }

    @discardableResult
    func moveToTrash(_ urls: [URL]) throws -> [URL] {
        var trashedURLs: [URL] = []

        for url in urls {
            var resultingURL: NSURL?
            try FileManager.default.trashItem(at: url, resultingItemURL: &resultingURL)
            if let resultingURL {
                trashedURLs.append(resultingURL as URL)
            }
        }

        return trashedURLs
    }

    func destinationsThatExist(for urls: [URL], in destinationDirectory: URL) -> [URL] {
        urls
            .map { destinationDirectory.appendingPathComponent($0.lastPathComponent) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    private func availableDestinationURL(for proposedURL: URL) -> URL {
        guard FileManager.default.fileExists(atPath: proposedURL.path) else {
            return proposedURL
        }

        let directory = proposedURL.deletingLastPathComponent()
        let baseName = proposedURL.deletingPathExtension().lastPathComponent
        let pathExtension = proposedURL.pathExtension

        var counter = 2
        while true {
            let candidateName = pathExtension.isEmpty
                ? "\(baseName) \(counter)"
                : "\(baseName) \(counter).\(pathExtension)"
            let candidate = directory.appendingPathComponent(candidateName)
            if !FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
            counter += 1
        }
    }
}
