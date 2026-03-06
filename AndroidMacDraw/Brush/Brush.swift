import Foundation
import AppKit

/// Protocol for all brush types.
protocol Brush {
    var name: String { get }
    var displayName: String { get }
    var minWidth: CGFloat { get }
    var maxWidth: CGFloat { get }
    var defaultOpacity: CGFloat { get }

    /// Create a new stroke configured for this brush.
    func createStroke(color: NSColor, size: CGFloat) -> Stroke
}

extension Brush {
    func createStroke(color: NSColor, size: CGFloat) -> Stroke {
        let scale = size / 10.0  // Normalize around size 10
        return Stroke(
            brushType: name,
            color: color,
            minWidth: minWidth * scale,
            maxWidth: maxWidth * scale,
            opacity: defaultOpacity
        )
    }
}
