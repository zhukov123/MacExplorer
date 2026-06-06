import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windowControllers: [MainWindowController] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureMainMenu()
        newWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    @objc func newWindow(_ sender: Any?) {
        openWindow(startURL: FileManager.default.homeDirectoryForCurrentUser)
    }

    func openWindow(startURL: URL) {
        let controller = MainWindowController(startURL: startURL)
        controller.onRequestNewWindow = { [weak self] url in
            self?.openWindow(startURL: url)
        }
        controller.onClose = { [weak self, weak controller] in
            guard let controller else { return }
            self?.windowControllers.removeAll { $0 === controller }
        }

        windowControllers.append(controller)
        controller.showWindow(nil)
        controller.window?.makeKeyAndOrderFront(nil)
        controller.window?.orderFrontRegardless()
    }

    private func configureMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(
            withTitle: "Quit MacExplorer",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let fileMenuItem = NSMenuItem()
        let fileMenu = NSMenu(title: "File")
        fileMenu.addItem(withTitle: "New Window", action: #selector(AppDelegate.newWindow(_:)), keyEquivalent: "n")
        fileMenuItem.submenu = fileMenu
        mainMenu.addItem(fileMenuItem)

        let goMenuItem = NSMenuItem()
        let goMenu = NSMenu(title: "Go")
        goMenu.addItem(withTitle: "Back", action: #selector(MainWindowController.goBack(_:)), keyEquivalent: "[")
        goMenu.addItem(withTitle: "Forward", action: #selector(MainWindowController.goForward(_:)), keyEquivalent: "]")

        let upItem = NSMenuItem(title: "Up", action: #selector(MainWindowController.goUp(_:)), keyEquivalent: "\u{1E}")
        upItem.keyEquivalentModifierMask = [.command]
        goMenu.addItem(upItem)

        goMenu.addItem(withTitle: "Focus Path Bar", action: #selector(MainWindowController.focusPathBar(_:)), keyEquivalent: "l")
        goMenu.addItem(withTitle: "Refresh", action: #selector(MainWindowController.refresh(_:)), keyEquivalent: "r")
        goMenuItem.submenu = goMenu
        mainMenu.addItem(goMenuItem)

        let networkMenuItem = NSMenuItem()
        let networkMenu = NSMenu(title: "Network")
        networkMenu.addItem(withTitle: "Add Network Favorite...", action: #selector(MainWindowController.addNetworkFavorite(_:)), keyEquivalent: "")
        networkMenuItem.submenu = networkMenu
        mainMenu.addItem(networkMenuItem)

        NSApp.mainMenu = mainMenu
    }
}
