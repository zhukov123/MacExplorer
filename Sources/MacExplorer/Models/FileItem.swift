import Foundation

struct FileItem {
    let url: URL
    let name: String
    let isDirectory: Bool
    let isPackage: Bool
    let modificationDate: Date?
    let fileSize: Int64?
    let typeDescription: String

    var isBrowsableFolder: Bool {
        isDirectory && !isPackage
    }

    var sizeDescription: String {
        guard !isDirectory, let fileSize else { return "" }
        return ByteFormatting.string(fromByteCount: fileSize)
    }
}
