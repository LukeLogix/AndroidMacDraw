import Foundation
import AppKit

/// Lasso selection tool: draw a freeform selection path.
class LassoTool: Tool {
    let name = "lasso"
    var cursor: NSCursor { .crosshair }

    let selectionManager = SelectionManager()
    private var isDrawingSelection = false

    func handleMouseDown(at point: StrokePoint, canvas: CanvasState) {
        // Start new selection path
        selectionManager.clear()
        selectionManager.beginPath(at: point.position)
        isDrawingSelection = true
    }

    func handleMouseDragged(at point: StrokePoint, canvas: CanvasState) {
        guard isDrawingSelection else { return }
        selectionManager.addPoint(point.position)
    }

    func handleMouseUp(at point: StrokePoint, canvas: CanvasState) {
        guard isDrawingSelection else { return }
        selectionManager.closePath()
        isDrawingSelection = false
    }
}
