import Foundation

/// A single sampled point in a stroke, with tablet data.
struct StrokePoint {
    let position: CGPoint
    let pressure: CGFloat     // 0.0~1.0 from S Pen (or 1.0 for mouse)
    let tiltX: CGFloat        // Horizontal tilt (-1.0~1.0)
    let tiltY: CGFloat        // Vertical tilt (-1.0~1.0)
    let timestamp: TimeInterval
}

// MARK: - CGPoint math helpers

extension CGPoint {
    static func - (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
        return CGPoint(x: lhs.x - rhs.x, y: lhs.y - rhs.y)
    }

    static func + (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
        return CGPoint(x: lhs.x + rhs.x, y: lhs.y + rhs.y)
    }

    static func * (lhs: CGPoint, rhs: CGFloat) -> CGPoint {
        return CGPoint(x: lhs.x * rhs, y: lhs.y * rhs)
    }

    func length() -> CGFloat {
        return sqrt(x * x + y * y)
    }

    func normalized() -> CGPoint {
        let len = length()
        guard len > 0.001 else { return CGPoint(x: 1, y: 0) }
        return CGPoint(x: x / len, y: y / len)
    }

    func distance(to other: CGPoint) -> CGFloat {
        return (self - other).length()
    }
}
