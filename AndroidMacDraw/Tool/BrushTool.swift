import Foundation
import AppKit

/// Drawing tool that uses the currently selected brush.
class BrushTool: Tool {
    let name = "brush"
    var cursor: NSCursor { .crosshair }

    func handleMouseDown(at point: StrokePoint, canvas: CanvasState) {
        let stroke = canvas.currentBrush.createStroke(color: canvas.currentColor, size: canvas.brushSize)
        stroke.addPoint(point)
        canvas.activeStroke = stroke
    }

    func handleMouseDragged(at point: StrokePoint, canvas: CanvasState) {
        canvas.activeStroke?.addPoint(point)
    }

    func handleMouseUp(at point: StrokePoint, canvas: CanvasState) {
        guard let stroke = canvas.activeStroke else { return }
        stroke.addPoint(point)

        // Commit stroke to current layer
        if let layer = canvas.layerManager.currentLayer {
            layer.strokes.append(stroke)

            // Record undo action
            let layerIndex = canvas.layerManager.currentLayerIndex
            canvas.undoManager.recordAction(
                DrawingAction.addStroke(layerIndex: layerIndex, stroke: stroke)
            )
        }

        canvas.activeStroke = nil
    }
}
