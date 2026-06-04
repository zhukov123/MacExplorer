import Foundation

enum DateFormatting {
    static func string(from date: Date?) -> String {
        guard let date else { return "" }

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
