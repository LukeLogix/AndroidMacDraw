import Foundation
import AppKit

/// Manages selection state: creating, modifying, and applying selections.
class SelectionManager {
    var selectionPath = SelectionPath()
    var moveOffset: CGPoint = .zero
    var isMoving: Bool = false

    func beginPath(at point: CGPoint) {
        selectionPath = SelectionPath()
        selectionPath.points.append(point)
        moveOffset = .zero
        isMoving = false
    }

    func addPoint(_ point: CGPoint) {
        selectionPath.points.append(point)
    }

    func closePath() {
        selectionPath.close()
    }

    func clear() {
        selectionPath = SelectionPath()
        moveOffset = .zero
        isMoving = false
    }

    /// Check if a point is inside the current selection.
    func contains(_ point: CGPoint) -> Bool {
        return selectionPath.contains(point)
    }

    /// Begin moving the selection.
    func beginMove(from point: CGPoint) {
        isMoving = true
        moveOffset = point
    }

    /// Update move offset.
    func updateMove(to point: CGPoint) {
        let dx = point.x - moveOffset.x
        let dy = point.y - moveOffset.y
        moveOffset = point

        // Move all selection points
        selectionPath.points = selectionPath.points.map {
            CGPoint(x: $0.x + dx, y: $0.y + dy)
        }
    }

    /// End moving.
    func endMove() {
        isMoving = false
    }
}
