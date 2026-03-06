import Cocoa

/// Side panel showing layer list with visibility toggles, opacity sliders, and controls.
class LayerPanelView: NSView {
    private var canvasState: CanvasState
    private var scrollView: NSScrollView!
    private var tableView: NSTableView!
    private var addButton: NSButton!
    private var removeButton: NSButton!

    init(canvasState: CanvasState) {
        self.canvasState = canvasState
        super.init(frame: .zero)
        setupUI()

        canvasState.layerManager.onLayersChanged = { [weak self] in
            self?.tableView.reloadData()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not implemented")
    }

    private func setupUI() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor

        // Title
        let titleLabel = NSTextField(labelWithString: "Layers")
        titleLabel.font = .boldSystemFont(ofSize: 13)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(titleLabel)

        // Table view for layers
        tableView = NSTableView()
        tableView.delegate = self
        tableView.dataSource = self
        tableView.headerView = nil
        tableView.rowHeight = 36
        tableView.selectionHighlightStyle = .regular

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("LayerColumn"))
        column.title = "Layer"
        tableView.addTableColumn(column)

        scrollView = NSScrollView()
        scrollView.documentView = tableView
        scrollView.hasVerticalScroller = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scrollView)

        // Add / Remove buttons
        addButton = NSButton(title: "+", target: self, action: #selector(addLayer))
        addButton.bezelStyle = .smallSquare
        addButton.translatesAutoresizingMaskIntoConstraints = false
        addSubview(addButton)

        removeButton = NSButton(title: "-", target: self, action: #selector(removeLayer))
        removeButton.bezelStyle = .smallSquare
        removeButton.translatesAutoresizingMaskIntoConstraints = false
        addSubview(removeButton)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),

            scrollView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: addButton.topAnchor, constant: -4),

            addButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            addButton.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            addButton.widthAnchor.constraint(equalToConstant: 30),

            removeButton.leadingAnchor.constraint(equalTo: addButton.trailingAnchor, constant: 4),
            removeButton.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            removeButton.widthAnchor.constraint(equalToConstant: 30),
        ])
    }

    @objc private func addLayer() {
        let index = canvasState.layerManager.layers.count + 1
        canvasState.layerManager.addLayer(name: "Layer \(index)")
        tableView.reloadData()
        canvasState.onNeedsDisplay?()
    }

    @objc private func removeLayer() {
        let selected = canvasState.layerManager.currentLayerIndex
        canvasState.layerManager.removeLayer(at: selected)
        tableView.reloadData()
        canvasState.onNeedsDisplay?()
    }
}

// MARK: - NSTableViewDataSource & Delegate

extension LayerPanelView: NSTableViewDataSource, NSTableViewDelegate {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return canvasState.layerManager.layers.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let layer = canvasState.layerManager.layers[row]

        let cellView = NSView(frame: NSRect(x: 0, y: 0, width: 180, height: 36))

        // Visibility toggle
        let visButton = NSButton(checkboxWithTitle: "", target: self, action: #selector(toggleVisibility(_:)))
        visButton.state = layer.isVisible ? .on : .off
        visButton.tag = row
        visButton.frame = NSRect(x: 4, y: 8, width: 20, height: 20)
        cellView.addSubview(visButton)

        // Layer name
        let nameLabel = NSTextField(labelWithString: layer.name)
        nameLabel.font = .systemFont(ofSize: 12)
        nameLabel.frame = NSRect(x: 28, y: 8, width: 100, height: 20)
        if row == canvasState.layerManager.currentLayerIndex {
            nameLabel.font = .boldSystemFont(ofSize: 12)
        }
        cellView.addSubview(nameLabel)

        // Opacity label
        let opacityLabel = NSTextField(labelWithString: "\(Int(layer.opacity * 100))%")
        opacityLabel.font = .systemFont(ofSize: 10)
        opacityLabel.textColor = .secondaryLabelColor
        opacityLabel.frame = NSRect(x: 140, y: 8, width: 40, height: 20)
        cellView.addSubview(opacityLabel)

        return cellView
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        let selected = tableView.selectedRow
        if selected >= 0 {
            canvasState.layerManager.selectLayer(at: selected)
        }
    }

    @objc private func toggleVisibility(_ sender: NSButton) {
        canvasState.layerManager.toggleVisibility(at: sender.tag)
        tableView.reloadData()
        canvasState.onNeedsDisplay?()
    }
}
