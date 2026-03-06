import Foundation

/// Actions that can be undone/redone.
enum DrawingAction {
    case addStroke(layerIndex: Int, stroke: Stroke)
    case removeStroke(layerIndex: Int, stroke: Stroke, strokeIndex: Int)
    case addLayer(layerIndex: Int)
    case removeLayer(layerIndex: Int, layer: Layer)
}

/// Custom undo manager for drawing operations.
/// Uses action-based undo instead of NSUndoManager for better control over texture state.
class DrawingUndoManager {
    private var undoStack: [DrawingAction] = []
    private var redoStack: [DrawingAction] = []
    private let maxUndoSteps = 50

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    var onStateChanged: (() -> Void)?

    func recordAction(_ action: DrawingAction) {
        undoStack.append(action)
        redoStack.removeAll()

        // Trim to max steps
        if undoStack.count > maxUndoSteps {
            undoStack.removeFirst()
        }

        onStateChanged?()
    }

    func undo() {
        guard let action = undoStack.popLast() else { return }
        redoStack.append(action)
        // The actual reversal of the action is handled by the caller
        // who inspects the action type and reverses it
        onStateChanged?()
    }

    func redo() {
        guard let action = redoStack.popLast() else { return }
        undoStack.append(action)
        onStateChanged?()
    }

    /// Get the last undone action (for performing the actual undo).
    var lastUndoneAction: DrawingAction? {
        return redoStack.last
    }

    /// Get the last action to redo (for performing the actual redo).
    var lastRedoAction: DrawingAction? {
        return undoStack.last
    }

    func clear() {
        undoStack.removeAll()
        redoStack.removeAll()
        onStateChanged?()
    }
}
