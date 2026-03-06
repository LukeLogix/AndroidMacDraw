import Cocoa
import MetalKit

/// Root view controller that assembles the canvas, toolbar, and layer panel.
class CanvasViewController: NSViewController {
    private var canvasView: MetalCanvasView!
    private var toolbarView: ToolbarView!
    private var layerPanelView: LayerPanelView!
    private var canvasState: CanvasState!

    override func loadView() {
        self.view = NSView()
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        // Initialize shared canvas state
        canvasState = CanvasState()

        // Create Metal canvas view
        guard let device = MTLCreateSystemDefaultDevice() else {
            fatalError("Metal is not supported on this device")
        }

        canvasView = MetalCanvasView(frame: .zero, device: device)
        canvasView.canvasState = canvasState
        canvasView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(canvasView)

        // Create toolbar
        toolbarView = ToolbarView(canvasState: canvasState)
        toolbarView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toolbarView)

        // Create layer panel
        layerPanelView = LayerPanelView(canvasState: canvasState)
        layerPanelView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(layerPanelView)

        // Layout: toolbar (top, 48px) | canvas (center) | layer panel (right, 200px)
        NSLayoutConstraint.activate([
            // Toolbar at top
            toolbarView.topAnchor.constraint(equalTo: view.topAnchor),
            toolbarView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbarView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbarView.heightAnchor.constraint(equalToConstant: 48),

            // Layer panel on right
            layerPanelView.topAnchor.constraint(equalTo: toolbarView.bottomAnchor),
            layerPanelView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            layerPanelView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            layerPanelView.widthAnchor.constraint(equalToConstant: 200),

            // Canvas fills remaining space
            canvasView.topAnchor.constraint(equalTo: toolbarView.bottomAnchor),
            canvasView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            canvasView.trailingAnchor.constraint(equalTo: layerPanelView.leadingAnchor),
            canvasView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])

        // Set up keyboard shortcuts
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            return self?.handleKeyDown(event) ?? event
        }
    }

    private func handleKeyDown(_ event: NSEvent) -> NSEvent? {
        let cmd = event.modifierFlags.contains(.command)
        let shift = event.modifierFlags.contains(.shift)

        switch event.charactersIgnoringModifiers {
        case "z":
            if cmd && shift {
                canvasState.undoManager.redo()
                canvasView.setNeedsDisplay(canvasView.bounds)
                return nil
            } else if cmd {
                canvasState.undoManager.undo()
                canvasView.setNeedsDisplay(canvasView.bounds)
                return nil
            }
        case "s":
            if cmd {
                saveDocument()
                return nil
            }
        case "e":
            if cmd {
                exportPNG()
                return nil
            }
        case " ":
            // Space = temporary pan tool
            canvasView.activateTemporaryPanMode()
            return nil
        case "+", "=":
            if cmd {
                canvasView.zoomIn()
                return nil
            }
        case "-":
            if cmd {
                canvasView.zoomOut()
                return nil
            }
        default:
            break
        }
        return event
    }

    private func saveDocument() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.init(filenameExtension: "amdraw")!]
        panel.nameFieldStringValue = "Untitled.amdraw"

        panel.beginSheetModal(for: view.window!) { response in
            if response == .OK, let url = panel.url {
                DocumentManager.shared.save(canvasState: self.canvasState, to: url)
            }
        }
    }

    private func exportPNG() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "export.png"

        panel.beginSheetModal(for: view.window!) { response in
            if response == .OK, let url = panel.url {
                DocumentManager.shared.exportPNG(canvasState: self.canvasState, to: url)
            }
        }
    }
}
