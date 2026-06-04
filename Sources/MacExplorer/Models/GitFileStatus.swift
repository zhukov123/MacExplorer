import Foundation

enum GitFileStatus: String {
    case modified = "M"
    case added = "A"
    case deleted = "D"
    case untracked = "?"
    case ignored = "!"
    case clean = "clean"
}
