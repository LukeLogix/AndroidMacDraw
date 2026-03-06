import Cocoa

/// Top toolbar with brush selection, size slider, color picker, and undo/redo.
class ToolbarView: NSView {
    private var canvasState: CanvasState
    private var brushButtons: [NSButton] = []
    private var sizeSlider: NSSlider!
    private var sizeLabel: NSTextField!
    private var colorWell: NSColorWell!
    private var undoButton: NSButton!
    private var redoButton: NSButton!
    private var toolButtons: [NSButton] = []

    init(canvasState: CanvasState) {
        self.canvasState = canvasState
        super.init(frame: .zero)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not implemented")
    }

    private func setupUI() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        layer?.borderWidth = 0.5
        layer?.borderColor = NSColor.separatorColor.cgColor

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.spacing = 8
        stack.alignment = .centerY
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])

        // Separator helper
        func addSeparator() {
            let sep = NSBox()
            sep.boxType = .separator
            sep.translatesAutoresizingMaskIntoConstraints = false
            sep.widthAnchor.constraint(equalToConstant: 1).isActive = true
            sep.heightAnchor.constraint(equalToConstant: 30).isActive = true
            stack.addArrangedSubview(sep)
        }

        // --- Tool selection ---
        let toolLabel = NSTextField(labelWithString: "Tool:")
        toolLabel.font = .systemFont(ofSize: 11)
        stack.addArrangedSubview(toolLabel)

        let tools: [(String, Tool)] = [
            ("Brush", BrushTool()),
            ("Eraser", EraserTool()),
            ("Lasso", LassoTool()),
            ("Pan", PanTool()),
        ]

        for (title, tool) in tools {
            let btn = NSButton(title: title, target: self, action: #selector(toolSelected(_:)))
            btn.bezelStyle = .recessed
            btn.setButtonType(.onOff)
            btn.tag = toolButtons.count
            btn.font = .systemFont(ofSize: 11)
            if tool.name == canvasState.currentTool.name {
                btn.state = .on
            }
            toolButtons.append(btn)
            stack.addArrangedSubview(btn)
        }
        // Store tools for selection
        self.toolInstances = tools.map { $0.1 }

        addSeparator()

        // --- Brush selection ---
        let brushLabel = NSTextField(labelWithString: "Brush:")
        brushLabel.font = .systemFont(ofSize: 11)
        stack.addArrangedSubview(brushLabel)

        for (index, brush) in canvasState.brushes.enumerated() {
            let btn = NSButton(title: brush.displayName, target: self, action: #selector(brushSelected(_:)))
            btn.bezelStyle = .recessed
            btn.setButtonType(.onOff)
            btn.tag = index
            btn.font = .systemFont(ofSize: 11)
            if brush.name == canvasState.currentBrush.name {
                btn.state = .on
            }
            brushButtons.append(btn)
            stack.addArrangedSubview(btn)
        }

        addSeparator()

        // --- Size slider ---
        let sLabel = NSTextField(labelWithString: "Size:")
        sLabel.font = .systemFont(ofSize: 11)
        stack.addArrangedSubview(sLabel)

        sizeSlider = NSSlider(value: Double(canvasState.brushSize), minValue: 1, maxValue: 50, target: self, action: #selector(sizeChanged(_:)))
        sizeSlider.widthAnchor.constraint(equalToConstant: 100).isActive = true
        stack.addArrangedSubview(sizeSlider)

        sizeLabel = NSTextField(labelWithString: String(format: "%.0f", canvasState.brushSize))
        sizeLabel.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        sizeLabel.widthAnchor.constraint(equalToConstant: 24).isActive = true
        stack.addArrangedSubview(sizeLabel)

        addSeparator()

        // --- Color ---
        colorWell = NSColorWell()
        colorWell.color = canvasState.currentColor
        colorWell.target = self
        colorWell.action = #selector(colorChanged(_:))
        colorWell.widthAnchor.constraint(equalToConstant: 30).isActive = true
        colorWell.heightAnchor.constraint(equalToConstant: 30).isActive = true
        stack.addArrangedSubview(colorWell)

        addSeparator()

        // --- Undo / Redo ---
        undoButton = NSButton(title: "Undo", target: self, action: #selector(undoTapped))
        undoButton.bezelStyle = .rounded
        undoButton.font = .systemFont(ofSize: 11)
        stack.addArrangedSubview(undoButton)

        redoButton = NSButton(title: "Redo", target: self, action: #selector(redoTapped))
        redoButton.bezelStyle = .rounded
        redoButton.font = .systemFont(ofSize: 11)
        stack.addArrangedSubview(redoButton)

        // Spacer
        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        stack.addArrangedSubview(spacer)
    }

    // MARK: - Tool storage

    private var toolInstances: [Tool] = []

    // MARK: - Actions

    @objc private func toolSelected(_ sender: NSButton) {
        let index = sender.tag
        guard index < toolInstances.count else { return }
        canvasState.currentTool = toolInstances[index]

        // Update button states
        for (i, btn) in toolButtons.enumerated() {
            btn.state = i == index ? .on : .off
        }
    }

    @objc private func brushSelected(_ sender: NSButton) {
        let index = sender.tag
        guard index < canvasState.brushes.count else { return }
        canvasState.currentBrush = canvasState.brushes[index]

        // Update button states
        for (i, btn) in brushButtons.enumerated() {
            btn.state = i == index ? .on : .off
        }

        // If selecting eraser brush, also switch to brush tool
        if canvasState.currentBrush is EraserBrush {
            canvasState.currentTool = BrushTool()
            for btn in toolButtons { btn.state = .off }
            toolButtons.first?.state = .on
        }
    }

    @objc private func sizeChanged(_ sender: NSSlider) {
        canvasState.brushSize = CGFloat(sender.floatValue)
        sizeLabel.stringValue = String(format: "%.0f", canvasState.brushSize)
    }

    @objc private func colorChanged(_ sender: NSColorWell) {
        canvasState.currentColor = sender.color
    }

    @objc private func undoTapped() {
        canvasState.undoManager.undo()
        canvasState.onNeedsDisplay?()
    }

    @objc private func redoTapped() {
        canvasState.undoManager.redo()
        canvasState.onNeedsDisplay?()
    }
}
