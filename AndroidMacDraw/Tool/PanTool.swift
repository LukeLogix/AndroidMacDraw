import Foundation
import AppKit

/// Pan tool: click and drag to pan the canvas.
class PanTool: Tool {
    let name = "pan"
    var cursor: NSCursor { .openHand }

    // Pan is handled directly in MetalCanvasView since it modifies view-level state.
    // These are no-ops — the view detects PanTool and handles panning in mouse events.
    func handleMouseDown(at point: StrokePoint, canvas: CanvasState) {}
    func handleMouseDragged(at point: StrokePoint, canvas: CanvasState) {}
    func handleMouseUp(at point: StrokePoint, canvas: CanvasState) {}
}
