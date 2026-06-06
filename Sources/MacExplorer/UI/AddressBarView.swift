import AppKit

@MainActor
final class AddressBarView: NSView, NSTextFieldDelegate {
    var onBack: (() -> Void)?
    var onForward: (() -> Void)?
    var onUp: (() -> Void)?
    var onRefresh: (() -> Void)?
    var onCopyPath: (() -> Void)?
    var onNewFolder: (() -> Void)?
    var onSubmitPath: ((String) -> Void)?
    var onNavigateToPath: ((URL) -> Void)?

    private let backButton = NSButton()
    private let forwardButton = NSButton()
    private let upButton = NSButton()
    private let refreshButton = NSButton()
    private let newFolderButton = NSButton()
    private let copyPathButton = NSButton()
    private let pathContainer = PathBarContainerView()
    private let breadcrumbStack = NSStackView()
    private let pathField = NSTextField()
    private var currentPath = ""

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    func setPath(_ path: String) {
        currentPath = path
        pathField.stringValue = path
        rebuildBreadcrumbs(for: path)
        showBreadcrumbs()
    }

    func setNavigationState(canGoBack: Bool, canGoForward: Bool) {
        backButton.isEnabled = canGoBack
        forwardButton.isEnabled = canGoForward
    }

    func focusPathField() {
        showPathEditor(selectAll: true)
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        showBreadcrumbs()
    }

    func controlTextDidBeginEditing(_ obj: Notification) {
        breadcrumbStack.isHidden = true
        pathField.isHidden = false
    }

    private func showPathEditor(selectAll: Bool) {
        breadcrumbStack.isHidden = true
        pathField.isHidden = false
        window?.makeFirstResponder(pathField)
        if selectAll {
            pathField.currentEditor()?.selectAll(nil)
        }
    }

    private func showBreadcrumbs() {
        pathField.isHidden = true
        breadcrumbStack.isHidden = false
    }

    private func setupView() {
        setAccessibilityIdentifier("addressBar")
        wantsLayer = true
        layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor

        let stack = NSStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 6, left: 8, bottom: 6, right: 8)
        addSubview(stack)

        configureIconButton(backButton, symbolName: "chevron.left", action: #selector(backPressed(_:)))
        configureIconButton(forwardButton, symbolName: "chevron.right", action: #selector(forwardPressed(_:)))
        configureIconButton(upButton, symbolName: "arrow.up", action: #selector(upPressed(_:)))
        configureIconButton(refreshButton, symbolName: "arrow.clockwise", action: #selector(refreshPressed(_:)))
        configureIconButton(newFolderButton, symbolName: "folder.badge.plus", action: #selector(newFolderPressed(_:)))
        configureIconButton(copyPathButton, symbolName: "doc.on.doc", action: #selector(copyPathPressed(_:)))

        pathContainer.translatesAutoresizingMaskIntoConstraints = false
        pathContainer.wantsLayer = true
        pathContainer.layer?.backgroundColor = NSColor.textBackgroundColor.cgColor
        pathContainer.layer?.cornerRadius = 5
        pathContainer.layer?.borderColor = NSColor.separatorColor.cgColor
        pathContainer.layer?.borderWidth = 1
        pathContainer.onMouseDown = { [weak self] in
            self?.showPathEditor(selectAll: false)
        }

        breadcrumbStack.translatesAutoresizingMaskIntoConstraints = false
        breadcrumbStack.orientation = .horizontal
        breadcrumbStack.alignment = .centerY
        breadcrumbStack.spacing = 2
        breadcrumbStack.edgeInsets = NSEdgeInsets(top: 0, left: 6, bottom: 0, right: 6)

        pathField.translatesAutoresizingMaskIntoConstraints = false
        pathField.lineBreakMode = .byTruncatingMiddle
        pathField.usesSingleLineMode = true
        pathField.placeholderString = "/Users/vishwa/Projects"
        pathField.setAccessibilityIdentifier("pathField")
        pathField.target = self
        pathField.action = #selector(pathSubmitted(_:))
        pathField.delegate = self
        pathField.isHidden = true
        pathField.isBordered = false
        pathField.drawsBackground = false

        pathContainer.addSubview(breadcrumbStack)
        pathContainer.addSubview(pathField)

        [backButton, forwardButton, upButton, refreshButton, newFolderButton, pathContainer, copyPathButton].forEach(stack.addArrangedSubview)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            pathContainer.heightAnchor.constraint(equalToConstant: 28),
            pathField.topAnchor.constraint(equalTo: pathContainer.topAnchor, constant: 4),
            pathField.leadingAnchor.constraint(equalTo: pathContainer.leadingAnchor, constant: 6),
            pathField.trailingAnchor.constraint(equalTo: pathContainer.trailingAnchor, constant: -6),
            pathField.bottomAnchor.constraint(equalTo: pathContainer.bottomAnchor, constant: -4),
            breadcrumbStack.topAnchor.constraint(equalTo: pathContainer.topAnchor),
            breadcrumbStack.leadingAnchor.constraint(equalTo: pathContainer.leadingAnchor),
            breadcrumbStack.trailingAnchor.constraint(lessThanOrEqualTo: pathContainer.trailingAnchor),
            breadcrumbStack.bottomAnchor.constraint(equalTo: pathContainer.bottomAnchor)
        ])
    }

    private func configureIconButton(_ button: NSButton, symbolName: String, action: Selector) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.bezelStyle = .texturedRounded
        button.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)
        button.setAccessibilityIdentifier("toolbarButton.\(symbolName)")
        button.imagePosition = .imageOnly
        button.target = self
        button.action = action
        button.widthAnchor.constraint(equalToConstant: 30).isActive = true
        button.heightAnchor.constraint(equalToConstant: 28).isActive = true
    }

    @objc private func backPressed(_ sender: Any?) {
        onBack?()
    }

    @objc private func forwardPressed(_ sender: Any?) {
        onForward?()
    }

    @objc private func upPressed(_ sender: Any?) {
        onUp?()
    }

    @objc private func refreshPressed(_ sender: Any?) {
        onRefresh?()
    }

    @objc private func copyPathPressed(_ sender: Any?) {
        onCopyPath?()
    }

    @objc private func newFolderPressed(_ sender: Any?) {
        onNewFolder?()
    }

    @objc private func pathSubmitted(_ sender: Any?) {
        onSubmitPath?(pathField.stringValue)
        showBreadcrumbs()
    }

    @objc private func breadcrumbPressed(_ sender: NSButton) {
        guard let path = (sender as? BreadcrumbButton)?.path else { return }
        onNavigateToPath?(URL(fileURLWithPath: path))
    }

    private func rebuildBreadcrumbs(for path: String) {
        breadcrumbStack.arrangedSubviews.forEach { view in
            breadcrumbStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        if path.hasPrefix("smb://") {
            let label = NSTextField(labelWithString: path)
            label.lineBreakMode = .byTruncatingMiddle
            breadcrumbStack.addArrangedSubview(label)
            return
        }

        let url = URL(fileURLWithPath: path).standardizedFileURL
        var components = url.pathComponents
        if components.isEmpty {
            components = [path]
        }

        var accumulatedPath = ""
        for (index, component) in components.enumerated() {
            if index > 0 {
                let separator = NSTextField(labelWithString: ">")
                separator.textColor = .secondaryLabelColor
                breadcrumbStack.addArrangedSubview(separator)
            }

            accumulatedPath = appendPathComponent(component, to: accumulatedPath)
            let title = component == "/" ? "Macintosh HD" : component
            let button = BreadcrumbButton(title: title, target: self, action: #selector(breadcrumbPressed(_:)))
            button.bezelStyle = .inline
            button.isBordered = false
            button.lineBreakMode = .byTruncatingTail
            button.path = accumulatedPath
            button.setAccessibilityIdentifier("pathBreadcrumb.\(index)")
            breadcrumbStack.addArrangedSubview(button)
        }
    }

    private func appendPathComponent(_ component: String, to path: String) -> String {
        if component == "/" { return "/" }
        if path == "/" { return "/\(component)" }
        if path.isEmpty { return component }
        return "\(path)/\(component)"
    }
}

private final class PathBarContainerView: NSView {
    var onMouseDown: (() -> Void)?

    override func mouseDown(with event: NSEvent) {
        onMouseDown?()
    }
}

private final class BreadcrumbButton: NSButton {
    var path = ""
}
