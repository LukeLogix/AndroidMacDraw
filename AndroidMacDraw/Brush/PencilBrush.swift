import Foundation
import AppKit

/// Pencil brush: textured feel, pressure affects opacity and width.
class PencilBrush: Brush {
    let name = "pencil"
    let displayName = "Pencil"
    let minWidth: CGFloat = 0.3
    let maxWidth: CGFloat = 3.0
    let defaultOpacity: CGFloat = 0.8
}
