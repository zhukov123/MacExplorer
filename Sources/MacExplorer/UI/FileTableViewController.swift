import AppKit

@MainActor
final class FileTableViewController: NSViewController, NSTableViewDataSource, NSTableViewDelegate {
    var onOpenFolder: ((URL) -> Void)?
    var onOpenFolderInNewWindow: ((URL) -> Void)?

    private let tableView = FileTableView()
    private let scrollView = NSScrollView()
    private let gitInfoPane = NSView()
    private let gitInfoLabel = NSTextField(labelWithString: "Git: Checking...")
    private let fileBrowserService = FileBrowserService()
    private let fileOperationService = FileOperationService()
    private let gitService = GitService()
    private let iconService = IconService()
    private var items: [FileItem] = []
    private var sortDescriptors: [NSSortDescriptor] = [
        NSSortDescriptor(key: "name", ascending: true, selector: #selector(NSString.localizedStandardCompare(_:)))
    ]
    private var directoryURL: URL?
    private var gitLoadGeneration = 0

    override func loadView() {
        view = NSView()
        setupTableView()
    }

    func loadDirectory(_ url: URL) {
        directoryURL = url
        gitLoadGeneration += 1
        let generation = gitLoadGeneration

        do {
            let directoryItems = try fileBrowserService.contentsOfDirectory(at: url)
            items = sortedItems(directoryItems)
            tableView.reloadData()
            setGitInfo(text: "Git: Checking...", color: .secondaryLabelColor)
            loadGitMetadataIfNeeded(for: url, items: directoryItems, generation: generation)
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

        gitInfoPane.translatesAutoresizingMaskIntoConstraints = false
        gitInfoPane.wantsLayer = true
        gitInfoPane.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        view.addSubview(gitInfoPane)

        gitInfoLabel.translatesAutoresizingMaskIntoConstraints = false
        gitInfoLabel.lineBreakMode = .byTruncatingMiddle
        gitInfoLabel.textColor = .secondaryLabelColor
        gitInfoPane.addSubview(gitInfoLabel)

        tableView.setAccessibilityIdentifier("fileTable")
        tableView.usesAlternatingRowBackgroundColors = true
        tableView.allowsMultipleSelection = true
        tableView.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        tableView.dataSource = self
        tableView.delegate = self
        tableView.doubleAction = #selector(openSelectedItem(_:))
        tableView.target = self
        tableView.onDeleteKey = { [weak self] in
            self?.moveSelectedItemsToTrash(includeClickedRow: false)
        }
        tableView.menu = makeContextMenu()
        tableView.registerForDraggedTypes([.fileURL])
        tableView.setDraggingSourceOperationMask(.move, forLocal: false)
        tableView.setDraggingSourceOperationMask(.move, forLocal: true)

        addColumn(id: "name", title: "Name", width: 360)
        addColumn(id: "modified", title: "Date Modified", width: 160)
        addColumn(id: "type", title: "Type", width: 140)
        addColumn(id: "size", title: "Size", width: 100)
        addColumn(id: "gitStatus", title: "Git Status", width: 90)
        addColumn(id: "lastCommit", title: "Last Commit", width: 260)
        tableView.sortDescriptors = sortDescriptors

        scrollView.documentView = tableView

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: gitInfoPane.topAnchor),

            gitInfoPane.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            gitInfoPane.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            gitInfoPane.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            gitInfoPane.heightAnchor.constraint(equalToConstant: 30),

            gitInfoLabel.leadingAnchor.constraint(equalTo: gitInfoPane.leadingAnchor, constant: 10),
            gitInfoLabel.trailingAnchor.constraint(equalTo: gitInfoPane.trailingAnchor, constant: -10),
            gitInfoLabel.centerYAnchor.constraint(equalTo: gitInfoPane.centerYAnchor)
        ])
    }

    private func addColumn(id: String, title: String, width: CGFloat) {
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(id))
        column.title = title
        column.width = width
        column.minWidth = id == "name" ? 220 : 80
        column.sortDescriptorPrototype = NSSortDescriptor(
            key: id,
            ascending: true,
            selector: #selector(NSString.localizedStandardCompare(_:))
        )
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
            return makeTextCell(text: DateFormatting.string(from: item.modificationDate), alignment: .left, item: item)
        case "type":
            return makeTextCell(text: item.typeDescription, alignment: .left, item: item)
        case "size":
            return makeTextCell(text: item.sizeDescription, alignment: .right, item: item)
        case "gitStatus":
            return makeTextCell(text: item.gitStatus, alignment: .left, item: item)
        case "lastCommit":
            return makeTextCell(text: item.lastCommit, alignment: .left, item: item)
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
        cell.textField?.textColor = textColor(for: item)
        cell.imageView?.image = iconService.icon(for: item.url)
        return cell
    }

    func tableView(_ tableView: NSTableView, sortDescriptorsDidChange oldDescriptors: [NSSortDescriptor]) {
        sortDescriptors = tableView.sortDescriptors.isEmpty ? sortDescriptors : tableView.sortDescriptors
        items = sortedItems(items)
        tableView.reloadData()
    }

    private func makeTextCell(text: String, alignment: NSTextAlignment, item: FileItem) -> NSTableCellView {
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
        cell.textField?.textColor = textColor(for: item)
        return cell
    }

    private func makeContextMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: "New Folder", action: #selector(newFolderFromContextMenu(_:)), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Open", action: #selector(openSelectedItem(_:)), keyEquivalent: "")
        menu.addItem(withTitle: "Open in New Window", action: #selector(openSelectedFolderInNewWindow(_:)), keyEquivalent: "")
        menu.addItem(withTitle: "Open in VS Code", action: #selector(openSelectedItemsInVSCode(_:)), keyEquivalent: "")
        menu.addItem(withTitle: "Copy Path", action: #selector(copySelectedPath(_:)), keyEquivalent: "")
        menu.addItem(withTitle: "Reveal in Finder", action: #selector(revealSelectedItem(_:)), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Move to Trash", action: #selector(moveSelectedItemsToTrashFromContextMenu(_:)), keyEquivalent: "")
        return menu
    }

    func createNewFolder() {
        guard let directoryURL else { return }

        do {
            let folderURL = try fileOperationService.createFolder(in: directoryURL)
            loadDirectory(directoryURL)
            selectItem(at: folderURL)
        } catch {
            showNewFolderError(error)
        }
    }

    @objc private func newFolderFromContextMenu(_ sender: Any?) {
        createNewFolder()
    }

    @objc private func openSelectedFolderInNewWindow(_ sender: Any?) {
        guard let item = selectedContextItem(), item.isBrowsableFolder else { return }
        onOpenFolderInNewWindow?(item.url)
    }

    @objc private func openSelectedItemsInVSCode(_ sender: Any?) {
        let urls = selectedContextURLs()
        guard !urls.isEmpty else { return }

        guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.microsoft.VSCode") else {
            showVSCodeError()
            return
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.open(urls, withApplicationAt: appURL, configuration: configuration)
    }

    @objc private func moveSelectedItemsToTrashFromContextMenu(_ sender: Any?) {
        moveSelectedItemsToTrash(includeClickedRow: true)
    }

    private func moveSelectedItemsToTrash(includeClickedRow: Bool) {
        let urls = selectedFileItemURLs(includeClickedRow: includeClickedRow)
        guard !urls.isEmpty, let directoryURL else { return }

        do {
            try fileOperationService.moveToTrash(urls)
            loadDirectory(directoryURL)
        } catch {
            showTrashError(error)
        }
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

    private func selectedFileItemURLs(includeClickedRow: Bool) -> [URL] {
        if includeClickedRow,
           tableView.clickedRow >= 0,
           items.indices.contains(tableView.clickedRow),
           !tableView.selectedRowIndexes.contains(tableView.clickedRow) {
            return [items[tableView.clickedRow].url]
        }

        return tableView.selectedRowIndexes.compactMap { row in
            items.indices.contains(row) ? items[row].url : nil
        }
    }

    private func selectedContextURLs() -> [URL] {
        if tableView.clickedRow >= 0, items.indices.contains(tableView.clickedRow) {
            return [items[tableView.clickedRow].url]
        }

        let selectedURLs = tableView.selectedRowIndexes.compactMap { row in
            items.indices.contains(row) ? items[row].url : nil
        }

        if !selectedURLs.isEmpty {
            return selectedURLs
        }

        return directoryURL.map { [$0] } ?? []
    }

    private func selectItem(at url: URL) {
        guard let row = items.firstIndex(where: { $0.url == url }) else { return }
        tableView.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        tableView.scrollRowToVisible(row)
    }

    private func sortedItems(_ items: [FileItem]) -> [FileItem] {
        items.sorted { lhs, rhs in
            if lhs.isBrowsableFolder != rhs.isBrowsableFolder {
                return lhs.isBrowsableFolder && !rhs.isBrowsableFolder
            }

            for descriptor in sortDescriptors {
                let result = compare(lhs, rhs, descriptor: descriptor)
                if result != .orderedSame {
                    return descriptor.ascending ? result == .orderedAscending : result == .orderedDescending
                }
            }

            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
    }

    private func compare(_ lhs: FileItem, _ rhs: FileItem, descriptor: NSSortDescriptor) -> ComparisonResult {
        switch descriptor.key {
        case "name":
            return lhs.name.localizedStandardCompare(rhs.name)
        case "modified":
            return compareDates(lhs.modificationDate, rhs.modificationDate)
        case "type":
            return lhs.typeDescription.localizedStandardCompare(rhs.typeDescription)
        case "size":
            return compareNumbers(lhs.fileSize, rhs.fileSize)
        case "gitStatus":
            return lhs.gitStatus.localizedStandardCompare(rhs.gitStatus)
        case "lastCommit":
            return lhs.lastCommit.localizedStandardCompare(rhs.lastCommit)
        default:
            return lhs.name.localizedStandardCompare(rhs.name)
        }
    }

    private func compareDates(_ lhs: Date?, _ rhs: Date?) -> ComparisonResult {
        switch (lhs, rhs) {
        case let (lhs?, rhs?):
            return lhs.compare(rhs)
        case (nil, nil):
            return .orderedSame
        case (nil, _):
            return .orderedDescending
        case (_, nil):
            return .orderedAscending
        }
    }

    private func compareNumbers(_ lhs: Int64?, _ rhs: Int64?) -> ComparisonResult {
        switch (lhs, rhs) {
        case let (lhs?, rhs?) where lhs < rhs:
            return .orderedAscending
        case let (lhs?, rhs?) where lhs > rhs:
            return .orderedDescending
        case (_?, _?):
            return .orderedSame
        case (nil, nil):
            return .orderedSame
        case (nil, _):
            return .orderedDescending
        case (_, nil):
            return .orderedAscending
        }
    }

    private func showLoadError(_ error: Error, for url: URL) {
        let alert = NSAlert(error: error)
        alert.messageText = "Cannot Load Folder"
        alert.informativeText = url.path
        alert.runModal()
    }

    func tableView(_ tableView: NSTableView, pasteboardWriterForRow row: Int) -> NSPasteboardWriting? {
        guard items.indices.contains(row) else { return nil }
        return items[row].url as NSURL
    }

    func tableView(
        _ tableView: NSTableView,
        validateDrop info: NSDraggingInfo,
        proposedRow row: Int,
        proposedDropOperation dropOperation: NSTableView.DropOperation
    ) -> NSDragOperation {
        guard targetDirectoryForDrop(row: row, dropOperation: dropOperation) != nil,
              !draggedFileURLs(from: info).isEmpty else {
            return []
        }

        return .move
    }

    func tableView(
        _ tableView: NSTableView,
        acceptDrop info: NSDraggingInfo,
        row: Int,
        dropOperation: NSTableView.DropOperation
    ) -> Bool {
        guard let targetDirectory = targetDirectoryForDrop(row: row, dropOperation: dropOperation) else {
            return false
        }

        let urls = draggedFileURLs(from: info).filter { $0.deletingLastPathComponent() != targetDirectory }
        guard !urls.isEmpty else { return false }

        do {
            let resolution = try askCollisionResolutionIfNeeded(for: urls, in: targetDirectory)
            guard let resolution else { return false }

            try fileOperationService.move(urls, to: targetDirectory, collisionResolution: resolution)
            if let directoryURL {
                loadDirectory(directoryURL)
            }
            return true
        } catch {
            showDropError(error)
            return false
        }
    }

    private func targetDirectoryForDrop(row: Int, dropOperation: NSTableView.DropOperation) -> URL? {
        if dropOperation == .on,
           items.indices.contains(row),
           items[row].isBrowsableFolder {
            return items[row].url
        }

        return directoryURL
    }

    private func draggedFileURLs(from info: NSDraggingInfo) -> [URL] {
        info.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL] ?? []
    }

    private func showDropError(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.messageText = "Cannot Move Items"
        alert.runModal()
    }

    private func showVSCodeError() {
        let alert = NSAlert()
        alert.messageText = "Cannot Open VS Code"
        alert.informativeText = "Visual Studio Code was not found on this Mac."
        alert.alertStyle = .warning
        alert.runModal()
    }

    private func askCollisionResolutionIfNeeded(
        for urls: [URL],
        in targetDirectory: URL
    ) throws -> FileOperationService.CollisionResolution? {
        let collisions = fileOperationService.destinationsThatExist(for: urls, in: targetDirectory)
        guard !collisions.isEmpty else { return .keepBoth }

        let alert = NSAlert()
        alert.messageText = collisions.count == 1 ? "Replace Existing Item?" : "Replace Existing Items?"
        alert.informativeText = collisionMessage(for: collisions)
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Replace")
        alert.addButton(withTitle: "Keep Both")
        alert.addButton(withTitle: "Cancel")

        switch alert.runModal() {
        case .alertFirstButtonReturn:
            return .replace
        case .alertSecondButtonReturn:
            return .keepBoth
        default:
            return nil
        }
    }

    private func collisionMessage(for collisions: [URL]) -> String {
        let names = collisions.prefix(5).map(\.lastPathComponent).joined(separator: "\n")
        let suffix = collisions.count > 5 ? "\n..." : ""
        return "The destination already contains:\n\(names)\(suffix)"
    }

    private func showNewFolderError(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.messageText = "Cannot Create Folder"
        alert.runModal()
    }

    private func showTrashError(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.messageText = "Cannot Move Items to Trash"
        alert.runModal()
    }

    private func loadGitMetadataIfNeeded(for url: URL, items directoryItems: [FileItem], generation: Int) {
        let gitService = self.gitService

        Task.detached(priority: .utility) {
            let metadata = gitService.metadata(for: url, items: directoryItems)

            await MainActor.run { [weak self] in
                guard let self,
                      self.gitLoadGeneration == generation,
                      self.directoryURL == url else {
                    return
                }

                guard let metadata else {
                    self.setGitInfo(text: "Git: Not a repository", color: .secondaryLabelColor)
                    return
                }

                self.items = self.sortedItems(self.items.map { item in
                    item.applyingGitMetadata(
                        status: metadata.statusByTopLevelPath[item.name] ?? "clean",
                        branch: metadata.branch,
                        lastCommit: metadata.lastCommitByTopLevelPath[item.name] ?? ""
                    )
                })
                self.tableView.reloadData()
                self.setGitInfo(text: "Branch: \(metadata.branch.isEmpty ? "unknown" : metadata.branch)", color: .labelColor)
            }
        }
    }

    private func setGitInfo(text: String, color: NSColor) {
        gitInfoLabel.stringValue = text
        gitInfoLabel.textColor = color
    }

    private func textColor(for item: FileItem) -> NSColor {
        item.gitStatus == "M" ? .systemGreen : .labelColor
    }
}

private final class FileTableView: NSTableView {
    var onDeleteKey: (() -> Void)?

    override func keyDown(with event: NSEvent) {
        let hasNoModifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty
        if hasNoModifiers, (event.keyCode == 51 || event.keyCode == 117) {
            onDeleteKey?()
            return
        }

        super.keyDown(with: event)
    }
}
