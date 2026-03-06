import Foundation
import AppKit

/// Eraser tool: uses the eraser brush to clear content.
class EraserTool: Tool {
    let name = "eraser"
    var cursor: NSCursor { .crosshair }

    private let eraserBrush = EraserBrush()

    func handleMouseDown(at point: StrokePoint, canvas: CanvasState) {
        let stroke = eraserBrush.createStroke(color: .clear, size: canvas.brushSize)
        stroke.addPoint(point)
        canvas.activeStroke = stroke
    }

    func handleMouseDragged(at point: StrokePoint, canvas: CanvasState) {
        canvas.activeStroke?.addPoint(point)
    }

    func handleMouseUp(at point: StrokePoint, canvas: CanvasState) {
        guard let stroke = canvas.activeStroke else { return }
        stroke.addPoint(point)

        if let layer = canvas.layerManager.currentLayer {
            layer.strokes.append(stroke)
            let layerIndex = canvas.layerManager.currentLayerIndex
            canvas.undoManager.recordAction(
                DrawingAction.addStroke(layerIndex: layerIndex, stroke: stroke)
            )
        }

        canvas.activeStroke = nil
    }
}
