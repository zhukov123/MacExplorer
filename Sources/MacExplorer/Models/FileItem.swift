import Foundation

struct FileItem: Sendable {
    let url: URL
    let name: String
    let isDirectory: Bool
    let isPackage: Bool
    let modificationDate: Date?
    let fileSize: Int64?
    let typeDescription: String
    let gitStatus: String
    let gitBranch: String
    let lastCommit: String

    var isBrowsableFolder: Bool {
        isDirectory && !isPackage
    }

    var sizeDescription: String {
        guard !isDirectory, let fileSize else { return "" }
        return ByteFormatting.string(fromByteCount: fileSize)
    }

    init(
        url: URL,
        name: String,
        isDirectory: Bool,
        isPackage: Bool,
        modificationDate: Date?,
        fileSize: Int64?,
        typeDescription: String,
        gitStatus: String = "",
        gitBranch: String = "",
        lastCommit: String = ""
    ) {
        self.url = url
        self.name = name
        self.isDirectory = isDirectory
        self.isPackage = isPackage
        self.modificationDate = modificationDate
        self.fileSize = fileSize
        self.typeDescription = typeDescription
        self.gitStatus = gitStatus
        self.gitBranch = gitBranch
        self.lastCommit = lastCommit
    }

    func applyingGitMetadata(status: String, branch: String, lastCommit: String) -> FileItem {
        FileItem(
            url: url,
            name: name,
            isDirectory: isDirectory,
            isPackage: isPackage,
            modificationDate: modificationDate,
            fileSize: fileSize,
            typeDescription: typeDescription,
            gitStatus: status,
            gitBranch: branch,
            lastCommit: lastCommit
        )
    }
}
