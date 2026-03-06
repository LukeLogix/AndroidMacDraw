import Foundation
import Metal

/// A single drawing layer with its own texture, visibility, and opacity.
class Layer: Identifiable {
    let id: UUID
    var name: String
    var isVisible: Bool = true
    var opacity: Float = 1.0
    var texture: MTLTexture?
    var strokes: [Stroke] = []

    init(name: String) {
        self.id = UUID()
        self.name = name
    }
}
