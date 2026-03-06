import Foundation
import AppKit

/// Watercolor brush: wide, very transparent, soft edges with spread effect.
class WatercolorBrush: Brush {
    let name = "watercolor"
    let displayName = "Watercolor"
    let minWidth: CGFloat = 5.0
    let maxWidth: CGFloat = 20.0
    let defaultOpacity: CGFloat = 0.3
}
