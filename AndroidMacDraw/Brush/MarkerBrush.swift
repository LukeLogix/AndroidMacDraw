import Foundation
import AppKit

/// Marker brush: semi-transparent, wider strokes. Pressure affects opacity.
class MarkerBrush: Brush {
    let name = "marker"
    let displayName = "Marker"
    let minWidth: CGFloat = 3.0
    let maxWidth: CGFloat = 12.0
    let defaultOpacity: CGFloat = 0.5
}
