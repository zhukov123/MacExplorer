import AppKit

@MainActor
final class SidebarViewController: NSViewController, NSOutlineViewDataSource, NSOutlineViewDelegate {
    var onNavigate: ((URL) -> Void)?

    private let outlineView = NSOutlineView()
    private let scrollView = NSScrollView()
    private let networkLocationStore: NetworkLocationStore
    private var sections: [SidebarItem] = []

    init(networkLocationStore: NetworkLocationStore = NetworkLocationStore()) {
        self.networkLocationStore = networkLocationStore
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func loadView() {
        view = NSView()
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor

        setupOutlineView()
        reloadItems()
    }

    private func setupOutlineView() {
        outlineView.setAccessibilityIdentifier("sidebarOutline")

        let column = NSTableColumn(identifier: .init("Sidebar"))
        column.title = "Locations"

        outlineView.addTableColumn(column)
        outlineView.outlineTableColumn = column
        outlineView.headerView = nil
        outlineView.rowSizeStyle = .default
        outlineView.style = .sourceList
        outlineView.dataSource = self
        outlineView.delegate = self
        outlineView.backgroundColor = .controlBackgroundColor
        outlineView.menu = makeContextMenu()

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.documentView = outlineView
        scrollView.hasVerticalScroller = true
        view.addSubview(scrollView)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    func reloadItems() {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let quickAccess = SidebarItem(
            title: "Quick Access",
            url: nil,
            children: [
                SidebarItem(title: "Home", url: home),
                SidebarItem(title: "Desktop", url: home.appendingPathComponent("Desktop")),
                SidebarItem(title: "Documents", url: home.appendingPathComponent("Documents")),
                SidebarItem(title: "Downloads", url: home.appendingPathComponent("Downloads")),
                SidebarItem(title: "Projects", url: home.appendingPathComponent("Documents/Code/GitHub"))
            ]
        )

        let volumesURL = URL(fileURLWithPath: "/Volumes")
        let mountedVolumes = (try? FileManager.default.contentsOfDirectory(
            at: volumesURL,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )) ?? []

        let thisMac = SidebarItem(
            title: "This Mac",
            url: nil,
            children: [SidebarItem(title: "Macintosh HD", url: URL(fileURLWithPath: "/"))]
                + mountedVolumes.map { SidebarItem(title: $0.lastPathComponent, url: $0) }
        )

        let savedNetworkLocations = networkLocationStore.all().compactMap { location -> SidebarItem? in
            guard let url = PathParser.url(fromUserInput: location.path) else { return nil }
            return SidebarItem(title: location.displayName, url: url, networkLocation: location)
        }

        sections = [
            quickAccess,
            thisMac,
            SidebarItem(title: "Network", url: nil, children: savedNetworkLocations),
            SidebarItem(title: "Git Repositories", url: nil, children: [])
        ]

        outlineView.reloadData()
        sections.forEach { outlineView.expandItem($0) }
    }

    func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
        guard let item = item as? SidebarItem else { return sections.count }
        return item.children.count
    }

    func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
        guard let item = item as? SidebarItem else { return sections[index] }
        return item.children[index]
    }

    func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool {
        guard let item = item as? SidebarItem else { return false }
        return !item.children.isEmpty
    }

    func outlineView(_ outlineView: NSOutlineView, shouldSelectItem item: Any) -> Bool {
        (item as? SidebarItem)?.url != nil
    }

    func outlineViewSelectionDidChange(_ notification: Notification) {
        let selectedRow = outlineView.selectedRow
        guard selectedRow >= 0,
              let item = outlineView.item(atRow: selectedRow) as? SidebarItem,
              let url = item.url else {
            return
        }
        onNavigate?(url)
    }

    func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
        guard let item = item as? SidebarItem else { return nil }

        let identifier = NSUserInterfaceItemIdentifier("SidebarCell")
        let cell = outlineView.makeView(withIdentifier: identifier, owner: self) as? NSTableCellView
            ?? NSTableCellView()

        if cell.identifier == nil {
            cell.identifier = identifier
            let textField = NSTextField(labelWithString: "")
            textField.translatesAutoresizingMaskIntoConstraints = false
            cell.textField = textField
            cell.addSubview(textField)
            NSLayoutConstraint.activate([
                textField.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 4),
                textField.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -4),
                textField.centerYAnchor.constraint(equalTo: cell.centerYAnchor)
            ])
        }

        cell.textField?.stringValue = item.title
        cell.textField?.font = item.url == nil ? .boldSystemFont(ofSize: NSFont.systemFontSize) : .systemFont(ofSize: NSFont.systemFontSize)
        return cell
    }

    private func makeContextMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: "Remove Network Favorite", action: #selector(removeSelectedNetworkFavorite(_:)), keyEquivalent: "")
        return menu
    }

    @objc private func removeSelectedNetworkFavorite(_ sender: Any?) {
        let row = outlineView.clickedRow >= 0 ? outlineView.clickedRow : outlineView.selectedRow
        guard row >= 0,
              let item = outlineView.item(atRow: row) as? SidebarItem,
              let location = item.networkLocation else {
            return
        }

        networkLocationStore.remove(location)
        reloadItems()
    }
}
