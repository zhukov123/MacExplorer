import AppKit

@MainActor
final class FileTableViewController: NSViewController, NSTableViewDataSource, NSTableViewDelegate {
    var onOpenFolder: ((URL) -> Void)?

    private let tableView = NSTableView()
    private let scrollView = NSScrollView()
    private let fileBrowserService = FileBrowserService()
    private let iconService = IconService()
    private var items: [FileItem] = []
    private var directoryURL: URL?

    override func loadView() {
        view = NSView()
        setupTableView()
    }

    func loadDirectory(_ url: URL) {
        directoryURL = url

        do {
            items = try fileBrowserService.contentsOfDirectory(at: url)
            tableView.reloadData()
        } catch {
            items = []
            tableView.reloadData()
            showLoadError(error, for: url)
        }
    }

    private func setupTableView() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.setAccessibilityIdentifier("fileTableScrollView")
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        view.addSubview(scrollView)

        tableView.setAccessibilityIdentifier("fileTable")
        tableView.usesAlternatingRowBackgroundColors = true
        tableView.allowsMultipleSelection = true
        tableView.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        tableView.dataSource = self
        tableView.delegate = self
        tableView.doubleAction = #selector(openSelectedItem(_:))
        tableView.target = self
        tableView.menu = makeContextMenu()

        addColumn(id: "name", title: "Name", width: 360)
        addColumn(id: "modified", title: "Date Modified", width: 160)
        addColumn(id: "type", title: "Type", width: 140)
        addColumn(id: "size", title: "Size", width: 100)

        scrollView.documentView = tableView

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func addColumn(id: String, title: String, width: CGFloat) {
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(id))
        column.title = title
        column.width = width
        column.minWidth = id == "name" ? 220 : 80
        tableView.addTableColumn(column)
    }

    func numberOfRows(in tableView: NSTableView) -> Int {
        items.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard let tableColumn, items.indices.contains(row) else { return nil }

        let item = items[row]
        switch tableColumn.identifier.rawValue {
        case "name":
            return makeNameCell(for: item)
        case "modified":
            return makeTextCell(text: DateFormatting.string(from: item.modificationDate), alignment: .left)
        case "type":
            return makeTextCell(text: item.typeDescription, alignment: .left)
        case "size":
            return makeTextCell(text: item.sizeDescription, alignment: .right)
        default:
            return nil
        }
    }

    @objc private func openSelectedItem(_ sender: Any?) {
        let row = tableView.clickedRow >= 0 ? tableView.clickedRow : tableView.selectedRow
        guard items.indices.contains(row) else { return }

        let item = items[row]
        if item.isBrowsableFolder {
            onOpenFolder?(item.url)
        } else {
            NSWorkspace.shared.open(item.url)
        }
    }

    private func makeNameCell(for item: FileItem) -> NSTableCellView {
        let identifier = NSUserInterfaceItemIdentifier("NameCell")
        let cell = tableView.makeView(withIdentifier: identifier, owner: self) as? NSTableCellView
            ?? NSTableCellView()

        if cell.identifier == nil {
            cell.identifier = identifier

            let imageView = NSImageView()
            imageView.translatesAutoresizingMaskIntoConstraints = false
            imageView.imageScaling = .scaleProportionallyDown
            cell.imageView = imageView
            cell.addSubview(imageView)

            let textField = NSTextField(labelWithString: "")
            textField.translatesAutoresizingMaskIntoConstraints = false
            textField.lineBreakMode = .byTruncatingMiddle
            cell.textField = textField
            cell.addSubview(textField)

            NSLayoutConstraint.activate([
                imageView.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 4),
                imageView.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
                imageView.widthAnchor.constraint(equalToConstant: 18),
                imageView.heightAnchor.constraint(equalToConstant: 18),

                textField.leadingAnchor.constraint(equalTo: imageView.trailingAnchor, constant: 8),
                textField.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -6),
                textField.centerYAnchor.constraint(equalTo: cell.centerYAnchor)
            ])
        }

        cell.textField?.stringValue = item.name
        cell.imageView?.image = iconService.icon(for: item.url)
        return cell
    }

    private func makeTextCell(text: String, alignment: NSTextAlignment) -> NSTableCellView {
        let identifier = NSUserInterfaceItemIdentifier("TextCell-\(alignment.rawValue)")
        let cell = tableView.makeView(withIdentifier: identifier, owner: self) as? NSTableCellView
            ?? NSTableCellView()

        if cell.identifier == nil {
            cell.identifier = identifier
            let textField = NSTextField(labelWithString: "")
            textField.translatesAutoresizingMaskIntoConstraints = false
            textField.lineBreakMode = .byTruncatingTail
            textField.alignment = alignment
            cell.textField = textField
            cell.addSubview(textField)
            NSLayoutConstraint.activate([
                textField.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 6),
                textField.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -6),
                textField.centerYAnchor.constraint(equalTo: cell.centerYAnchor)
            ])
        }

        cell.textField?.stringValue = text
        return cell
    }

    private func makeContextMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: "Open", action: #selector(openSelectedItem(_:)), keyEquivalent: "")
        menu.addItem(withTitle: "Copy Path", action: #selector(copySelectedPath(_:)), keyEquivalent: "")
        menu.addItem(withTitle: "Reveal in Finder", action: #selector(revealSelectedItem(_:)), keyEquivalent: "")
        return menu
    }

    @objc private func copySelectedPath(_ sender: Any?) {
        guard let item = selectedContextItem() else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(item.url.path, forType: .string)
    }

    @objc private func revealSelectedItem(_ sender: Any?) {
        guard let item = selectedContextItem() else { return }
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
    }

    private func selectedContextItem() -> FileItem? {
        let row = tableView.clickedRow >= 0 ? tableView.clickedRow : tableView.selectedRow
        guard items.indices.contains(row) else { return nil }
        return items[row]
    }

    private func showLoadError(_ error: Error, for url: URL) {
        let alert = NSAlert(error: error)
        alert.messageText = "Cannot Load Folder"
        alert.informativeText = url.path
        alert.runModal()
    }
}
