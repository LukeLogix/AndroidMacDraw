import Foundation

/// Manages the layer stack: add, delete, reorder, and select layers.
class LayerManager {
    private(set) var layers: [Layer] = []
    var currentLayerIndex: Int = 0

    var currentLayer: Layer? {
        guard currentLayerIndex >= 0 && currentLayerIndex < layers.count else { return nil }
        return layers[currentLayerIndex]
    }

    var onLayersChanged: (() -> Void)?

    func addLayer(name: String) {
        let layer = Layer(name: name)
        layers.append(layer)
        currentLayerIndex = layers.count - 1
        onLayersChanged?()
    }

    func removeLayer(at index: Int) {
        guard layers.count > 1 else { return }  // Keep at least one layer
        guard index >= 0 && index < layers.count else { return }
        layers.remove(at: index)
        currentLayerIndex = min(currentLayerIndex, layers.count - 1)
        onLayersChanged?()
    }

    func moveLayer(from: Int, to: Int) {
        guard from != to,
              from >= 0, from < layers.count,
              to >= 0, to < layers.count else { return }
        let layer = layers.remove(at: from)
        layers.insert(layer, at: to)
        currentLayerIndex = to
        onLayersChanged?()
    }

    func selectLayer(at index: Int) {
        guard index >= 0 && index < layers.count else { return }
        currentLayerIndex = index
        onLayersChanged?()
    }

    func toggleVisibility(at index: Int) {
        guard index >= 0 && index < layers.count else { return }
        layers[index].isVisible.toggle()
        onLayersChanged?()
    }

    func setOpacity(_ opacity: Float, at index: Int) {
        guard index >= 0 && index < layers.count else { return }
        layers[index].opacity = min(max(opacity, 0), 1)
        onLayersChanged?()
    }

    func renameLayer(_ name: String, at index: Int) {
        guard index >= 0 && index < layers.count else { return }
        layers[index].name = name
        onLayersChanged?()
    }
}
