import AppKit

@MainActor
final class MainWindowController: NSWindowController {
    private let addressBarView = AddressBarView()
    private let sidebarViewController = SidebarViewController()
    private let fileTableViewController = FileTableViewController()

    private var currentURL: URL
    private var history: [URL]
    private var historyIndex = 0

    init(startURL: URL = FileManager.default.homeDirectoryForCurrentUser) {
        currentURL = startURL
        history = [startURL]

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1120, height: 720),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "MacExplorer"
        window.minSize = NSSize(width: 820, height: 480)
        window.isReleasedWhenClosed = false
        window.sharingType = .readOnly

        if let screen = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.main {
            let visibleFrame = screen.visibleFrame
            let width = min(1120, visibleFrame.width - 80)
            let height = min(720, visibleFrame.height - 80)
            let frame = NSRect(
                x: visibleFrame.minX + 40,
                y: visibleFrame.maxY - height - 40,
                width: width,
                height: height
            )
            window.setFrame(frame, display: true)
        }

        super.init(window: window)

        setupContentView()
        setupCallbacks()
        navigate(to: startURL, addingHistory: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    @objc func goBack(_ sender: Any?) {
        guard historyIndex > 0 else { return }
        historyIndex -= 1
        navigate(to: history[historyIndex], addingHistory: false)
    }

    @objc func goForward(_ sender: Any?) {
        guard historyIndex < history.count - 1 else { return }
        historyIndex += 1
        navigate(to: history[historyIndex], addingHistory: false)
    }

    @objc func goUp(_ sender: Any?) {
        let parent = currentURL.deletingLastPathComponent()
        guard parent.path != currentURL.path else { return }
        navigate(to: parent)
    }

    @objc func refresh(_ sender: Any?) {
        navigate(to: currentURL, addingHistory: false)
    }

    @objc func focusPathBar(_ sender: Any?) {
        addressBarView.focusPathField()
    }

    private func setupContentView() {
        let contentView = NSView()
        contentView.translatesAutoresizingMaskIntoConstraints = false
        window?.contentView = contentView

        addressBarView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(addressBarView)

        let splitView = NSSplitView()
        splitView.translatesAutoresizingMaskIntoConstraints = false
        splitView.isVertical = true
        splitView.dividerStyle = .thin
        contentView.addSubview(splitView)

        splitView.addArrangedSubview(sidebarViewController.view)
        splitView.addArrangedSubview(fileTableViewController.view)

        sidebarViewController.view.widthAnchor.constraint(equalToConstant: 220).isActive = true

        NSLayoutConstraint.activate([
            addressBarView.topAnchor.constraint(equalTo: contentView.topAnchor),
            addressBarView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            addressBarView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            addressBarView.heightAnchor.constraint(equalToConstant: 44),

            splitView.topAnchor.constraint(equalTo: addressBarView.bottomAnchor),
            splitView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            splitView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            splitView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }

    private func setupCallbacks() {
        addressBarView.onBack = { [weak self] in self?.goBack(nil) }
        addressBarView.onForward = { [weak self] in self?.goForward(nil) }
        addressBarView.onUp = { [weak self] in self?.goUp(nil) }
        addressBarView.onRefresh = { [weak self] in self?.refresh(nil) }
        addressBarView.onCopyPath = { [weak self] in self?.copyCurrentPath() }
        addressBarView.onSubmitPath = { [weak self] path in self?.navigateToSubmittedPath(path) }

        sidebarViewController.onNavigate = { [weak self] url in
            self?.navigate(to: url)
        }

        fileTableViewController.onOpenFolder = { [weak self] url in
            self?.navigate(to: url)
        }
    }

    private func navigateToSubmittedPath(_ rawPath: String) {
        guard let url = PathParser.url(fromUserInput: rawPath) else {
            showNavigationError("That path could not be understood.")
            return
        }
        navigate(to: url)
    }

    private func navigate(to url: URL, addingHistory: Bool = true) {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            showNavigationError("The folder does not exist:\n\(url.path)")
            addressBarView.setPath(currentURL.path)
            return
        }

        currentURL = url.standardizedFileURL

        if addingHistory {
            if historyIndex < history.count - 1 {
                history.removeSubrange((historyIndex + 1)..<history.count)
            }
            history.append(currentURL)
            historyIndex = history.count - 1
        }

        window?.title = currentURL.lastPathComponent.isEmpty ? currentURL.path : currentURL.lastPathComponent
        addressBarView.setPath(currentURL.path)
        addressBarView.setNavigationState(canGoBack: historyIndex > 0, canGoForward: historyIndex < history.count - 1)
        fileTableViewController.loadDirectory(currentURL)
    }

    private func copyCurrentPath() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(currentURL.path, forType: .string)
    }

    private func showNavigationError(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "Cannot Open Folder"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.beginSheetModal(for: window!)
    }
}
