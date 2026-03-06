import Foundation
import AppKit

/// Eraser brush: clears content using clear blend mode.
class EraserBrush: Brush {
    let name = "eraser"
    let displayName = "Eraser"
    let minWidth: CGFloat = 5.0
    let maxWidth: CGFloat = 30.0
    let defaultOpacity: CGFloat = 1.0

    func createStroke(color: NSColor, size: CGFloat) -> Stroke {
        let scale = size / 10.0
        return Stroke(
            brushType: name,
            color: .clear,  // Color doesn't matter for eraser
            minWidth: minWidth * scale,
            maxWidth: maxWidth * scale,
            opacity: 1.0
        )
    }
}
