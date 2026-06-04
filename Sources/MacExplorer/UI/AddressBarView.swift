import AppKit

@MainActor
final class AddressBarView: NSView, NSTextFieldDelegate {
    var onBack: (() -> Void)?
    var onForward: (() -> Void)?
    var onUp: (() -> Void)?
    var onRefresh: (() -> Void)?
    var onCopyPath: (() -> Void)?
    var onSubmitPath: ((String) -> Void)?

    private let backButton = NSButton()
    private let forwardButton = NSButton()
    private let upButton = NSButton()
    private let refreshButton = NSButton()
    private let copyPathButton = NSButton()
    private let pathField = NSTextField()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    func setPath(_ path: String) {
        pathField.stringValue = path
    }

    func setNavigationState(canGoBack: Bool, canGoForward: Bool) {
        backButton.isEnabled = canGoBack
        forwardButton.isEnabled = canGoForward
    }

    func focusPathField() {
        window?.makeFirstResponder(pathField)
        pathField.currentEditor()?.selectAll(nil)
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
        configureIconButton(copyPathButton, symbolName: "doc.on.doc", action: #selector(copyPathPressed(_:)))

        pathField.translatesAutoresizingMaskIntoConstraints = false
        pathField.lineBreakMode = .byTruncatingMiddle
        pathField.usesSingleLineMode = true
        pathField.placeholderString = "/Users/vishwa/Projects"
        pathField.setAccessibilityIdentifier("pathField")
        pathField.target = self
        pathField.action = #selector(pathSubmitted(_:))
        pathField.delegate = self

        [backButton, forwardButton, upButton, refreshButton, pathField, copyPathButton].forEach(stack.addArrangedSubview)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            pathField.heightAnchor.constraint(equalToConstant: 28)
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

    @objc private func pathSubmitted(_ sender: Any?) {
        onSubmitPath?(pathField.stringValue)
    }
}
