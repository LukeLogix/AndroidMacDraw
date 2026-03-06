import Foundation
import AppKit

/// Shared state for the entire drawing application.
/// Holds current tool, brush, color, layers, and undo manager.
class CanvasState: ObservableObject {
    // Canvas dimensions (logical pixels, independent of zoom)
    var canvasWidth: Int = 4096
    var canvasHeight: Int = 4096

    // Transform (pan + zoom)
    var panOffset: CGPoint = .zero
    var zoomScale: CGFloat = 1.0

    // Current tool
    var currentTool: Tool {
        didSet { onToolChanged?() }
    }

    // Available brushes
    let brushes: [Brush] = [
        PenBrush(),
        PencilBrush(),
        MarkerBrush(),
        WatercolorBrush(),
        EraserBrush(),
    ]

    // Current brush settings
    var currentBrush: Brush {
        didSet { onBrushChanged?() }
    }
    var brushSize: CGFloat = 4.0 {
        didSet { onBrushChanged?() }
    }
    var currentColor: NSColor = .black {
        didSet { onColorChanged?() }
    }

    // Layer system
    let layerManager = LayerManager()

    // Undo/Redo
    let undoManager = DrawingUndoManager()

    // In-progress stroke (being drawn right now)
    var activeStroke: Stroke?

    // Callbacks for UI refresh
    var onToolChanged: (() -> Void)?
    var onBrushChanged: (() -> Void)?
    var onColorChanged: (() -> Void)?
    var onLayersChanged: (() -> Void)?
    var onNeedsDisplay: (() -> Void)?

    init() {
        let pen = PenBrush()
        self.currentBrush = pen
        self.currentTool = BrushTool()

        // Create initial layer
        layerManager.addLayer(name: "Layer 1")
    }

    /// Convert screen point to canvas point, accounting for pan and zoom.
    func screenToCanvas(_ screenPoint: CGPoint, viewSize: CGSize) -> CGPoint {
        let centerX = viewSize.width / 2.0
        let centerY = viewSize.height / 2.0

        let x = (screenPoint.x - centerX - panOffset.x) / zoomScale + CGFloat(canvasWidth) / 2.0
        let y = (screenPoint.y - centerY - panOffset.y) / zoomScale + CGFloat(canvasHeight) / 2.0

        return CGPoint(x: x, y: y)
    }

    /// Convert canvas point to screen point.
    func canvasToScreen(_ canvasPoint: CGPoint, viewSize: CGSize) -> CGPoint {
        let centerX = viewSize.width / 2.0
        let centerY = viewSize.height / 2.0

        let x = (canvasPoint.x - CGFloat(canvasWidth) / 2.0) * zoomScale + centerX + panOffset.x
        let y = (canvasPoint.y - CGFloat(canvasHeight) / 2.0) * zoomScale + centerY + panOffset.y

        return CGPoint(x: x, y: y)
    }
}
