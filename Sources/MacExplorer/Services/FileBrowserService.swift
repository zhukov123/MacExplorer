import AppKit
import UniformTypeIdentifiers

@MainActor
final class FileBrowserService {
    func contentsOfDirectory(at url: URL) throws -> [FileItem] {
        let resourceKeys: Set<URLResourceKey> = [
            .isDirectoryKey,
            .isPackageKey,
            .contentModificationDateKey,
            .fileSizeKey,
            .localizedTypeDescriptionKey,
            .contentTypeKey
        ]

        let urls = try FileManager.default.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: Array(resourceKeys),
            options: [.skipsHiddenFiles]
        )

        return try urls
            .map { try makeFileItem(from: $0) }
            .sorted(by: sortFoldersFirstThenName)
    }

    private func makeFileItem(from url: URL) throws -> FileItem {
        let values = try url.resourceValues(forKeys: [
            .isDirectoryKey,
            .isPackageKey,
            .contentModificationDateKey,
            .fileSizeKey,
            .localizedTypeDescriptionKey,
            .contentTypeKey
        ])

        let isDirectory = values.isDirectory ?? false
        let isPackage = values.isPackage ?? NSWorkspace.shared.isFilePackage(atPath: url.path)
        let displayName = FileManager.default.displayName(atPath: url.path)

        return FileItem(
            url: url,
            name: displayName,
            isDirectory: isDirectory,
            isPackage: isPackage,
            modificationDate: values.contentModificationDate,
            fileSize: values.fileSize.map(Int64.init),
            typeDescription: typeDescription(for: url, values: values, isDirectory: isDirectory, isPackage: isPackage)
        )
    }

    private func typeDescription(for url: URL, values: URLResourceValues, isDirectory: Bool, isPackage: Bool) -> String {
        if isPackage {
            return values.localizedTypeDescription ?? "Package"
        }

        if isDirectory {
            return "Folder"
        }

        if let description = values.localizedTypeDescription, !description.isEmpty {
            return description
        }

        if let contentType = values.contentType {
            return contentType.localizedDescription ?? contentType.identifier
        }

        let ext = url.pathExtension
        return ext.isEmpty ? "File" : "\(ext.uppercased()) File"
    }

    private func sortFoldersFirstThenName(_ lhs: FileItem, _ rhs: FileItem) -> Bool {
        if lhs.isBrowsableFolder != rhs.isBrowsableFolder {
            return lhs.isBrowsableFolder && !rhs.isBrowsableFolder
        }

        return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
    }
}
