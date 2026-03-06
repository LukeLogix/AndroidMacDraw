import Foundation
import AppKit

/// A complete stroke: a series of points with brush type, color, and width settings.
class Stroke {
    var points: [StrokePoint]
    var brushType: String     // Matches Brush.name
    var color: NSColor
    var minWidth: CGFloat
    var maxWidth: CGFloat
    var opacity: CGFloat

    init(brushType: String, color: NSColor, minWidth: CGFloat, maxWidth: CGFloat, opacity: CGFloat = 1.0) {
        self.points = []
        self.brushType = brushType
        self.color = color
        self.minWidth = minWidth
        self.maxWidth = maxWidth
        self.opacity = opacity
    }

    func addPoint(_ point: StrokePoint) {
        points.append(point)
    }

    /// Calculate stroke width at a given pressure.
    func widthAt(pressure: CGFloat) -> CGFloat {
        return minWidth + pressure * (maxWidth - minWidth)
    }

    /// Catmull-Rom smoothing of stroke points.
    /// Returns interpolated points for smoother rendering.
    func smoothedPoints() -> [StrokePoint] {
        guard points.count >= 4 else { return points }

        var result: [StrokePoint] = []
        let segmentsPerCurve = 4

        for i in 0..<(points.count - 1) {
            let p0 = points[max(0, i - 1)]
            let p1 = points[i]
            let p2 = points[min(points.count - 1, i + 1)]
            let p3 = points[min(points.count - 1, i + 2)]

            for t in 0..<segmentsPerCurve {
                let f = CGFloat(t) / CGFloat(segmentsPerCurve)
                let pos = catmullRom(p0.position, p1.position, p2.position, p3.position, t: f)
                let pressure = lerp(p1.pressure, p2.pressure, t: f)
                let tiltX = lerp(p1.tiltX, p2.tiltX, t: f)
                let tiltY = lerp(p1.tiltY, p2.tiltY, t: f)
                let ts = p1.timestamp + (p2.timestamp - p1.timestamp) * Double(f)

                result.append(StrokePoint(
                    position: pos,
                    pressure: pressure,
                    tiltX: tiltX,
                    tiltY: tiltY,
                    timestamp: ts
                ))
            }
        }

        // Add last point
        result.append(points.last!)
        return result
    }

    // MARK: - Math Helpers

    private func catmullRom(_ p0: CGPoint, _ p1: CGPoint, _ p2: CGPoint, _ p3: CGPoint, t: CGFloat) -> CGPoint {
        let t2 = t * t
        let t3 = t2 * t

        let x = 0.5 * ((2 * p1.x) +
                        (-p0.x + p2.x) * t +
                        (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * t2 +
                        (-p0.x + 3 * p1.x - 3 * p2.x + p3.x) * t3)

        let y = 0.5 * ((2 * p1.y) +
                        (-p0.y + p2.y) * t +
                        (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * t2 +
                        (-p0.y + 3 * p1.y - 3 * p2.y + p3.y) * t3)

        return CGPoint(x: x, y: y)
    }

    private func lerp(_ a: CGFloat, _ b: CGFloat, t: CGFloat) -> CGFloat {
        return a + (b - a) * t
    }
}
