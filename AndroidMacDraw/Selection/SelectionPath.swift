import Foundation
import AppKit

/// A freeform selection path drawn by the user.
struct SelectionPath {
    var points: [CGPoint] = []
    var isClosed: Bool = false

    var isEmpty: Bool { points.count < 3 }

    /// Close the path by connecting last point to first.
    mutating func close() {
        guard points.count >= 3 else { return }
        isClosed = true
    }

    /// Convert to NSBezierPath for hit testing and rendering.
    func toBezierPath() -> NSBezierPath {
        let path = NSBezierPath()
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() {
            path.line(to: point)
        }
        if isClosed {
            path.close()
        }
        return path
    }

    /// Check if a point is inside the selection.
    func contains(_ point: CGPoint) -> Bool {
        guard isClosed else { return false }
        return toBezierPath().contains(point)
    }

    /// Get bounding rect of the selection.
    var boundingRect: CGRect {
        guard !points.isEmpty else { return .zero }
        var minX = CGFloat.infinity, minY = CGFloat.infinity
        var maxX = -CGFloat.infinity, maxY = -CGFloat.infinity
        for p in points {
            minX = min(minX, p.x)
            minY = min(minY, p.y)
            maxX = max(maxX, p.x)
            maxY = max(maxY, p.y)
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}
