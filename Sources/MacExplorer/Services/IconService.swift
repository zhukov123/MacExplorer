import AppKit

@MainActor
final class IconService {
    func icon(for fileURL: URL) -> NSImage {
        let icon = NSWorkspace.shared.icon(forFile: fileURL.path)
        icon.size = NSSize(width: 18, height: 18)
        return icon
    }

    func defaultApplicationIcon(for fileURL: URL) -> NSImage? {
        guard let appURL = NSWorkspace.shared.urlForApplication(toOpen: fileURL) else {
            return nil
        }

        let icon = NSWorkspace.shared.icon(forFile: appURL.path)
        icon.size = NSSize(width: 18, height: 18)
        return icon
    }

    func applicationsThatCanOpen(_ fileURL: URL) -> [(url: URL, icon: NSImage, name: String)] {
        NSWorkspace.shared.urlsForApplications(toOpen: fileURL).map { appURL in
            let icon = NSWorkspace.shared.icon(forFile: appURL.path)
            icon.size = NSSize(width: 18, height: 18)
            let name = FileManager.default.displayName(atPath: appURL.path)
            return (appURL, icon, name)
        }
    }
}
