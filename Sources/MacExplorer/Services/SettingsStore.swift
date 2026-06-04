import Foundation

final class SettingsStore {
    var showHiddenFiles: Bool {
        UserDefaults.standard.bool(forKey: "showHiddenFiles")
    }
}
