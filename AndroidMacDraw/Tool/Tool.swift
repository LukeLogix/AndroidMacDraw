import Foundation
import AppKit

/// Protocol for drawing tools that handle mouse/tablet input.
protocol Tool {
    var name: String { get }
    var cursor: NSCursor { get }

    func handleMouseDown(at point: StrokePoint, canvas: CanvasState)
    func handleMouseDragged(at point: StrokePoint, canvas: CanvasState)
    func handleMouseUp(at point: StrokePoint, canvas: CanvasState)
}
