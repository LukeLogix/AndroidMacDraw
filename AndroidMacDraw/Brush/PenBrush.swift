import Foundation
import AppKit

/// Pen brush: sharp edges, pressure affects width.
class PenBrush: Brush {
    let name = "pen"
    let displayName = "Pen"
    let minWidth: CGFloat = 0.5
    let maxWidth: CGFloat = 4.0
    let defaultOpacity: CGFloat = 1.0
}
