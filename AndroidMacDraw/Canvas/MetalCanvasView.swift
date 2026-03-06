import Cocoa
import MetalKit

/// Metal-backed canvas view that renders all layers and handles input events.
class MetalCanvasView: MTKView {
    var canvasState: CanvasState? {
        didSet { renderer?.canvasState = canvasState }
    }
    private var renderer: CanvasRenderer?
    private var isTemporaryPanMode = false
    private var isPanning = false
    private var lastPanPoint: CGPoint = .zero
    private var lastMagnification: CGFloat = 1.0

    // Tracking area for cursor updates
    private var trackingArea: NSTrackingArea?

    override init(frame: CGRect, device: MTLDevice?) {
        super.init(frame: frame, device: device)
        commonInit()
    }

    required init(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        guard let device = self.device else { return }
        renderer = CanvasRenderer(device: device, view: self)
        self.delegate = renderer
        self.isPaused = false
        self.enableSetNeedsDisplay = true
        self.preferredFramesPerSecond = 60

        // Accept tablet events
        wantsRestingTouches = true

        // Enable mouse tracking
        updateTrackingAreas()
    }

    override func updateTrackingAreas() {
        if let existing = trackingArea {
            removeTrackingArea(existing)
        }
        trackingArea = NSTrackingArea(
            rect: bounds,
            options: [.activeInKeyWindow, .mouseMoved, .mouseEnteredAndExited],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(trackingArea!)
    }

    override var acceptsFirstResponder: Bool { true }

    // MARK: - Zoom & Pan

    func zoomIn() {
        guard let state = canvasState else { return }
        state.zoomScale = min(state.zoomScale * 1.25, 20.0)
        setNeedsDisplay(bounds)
    }

    func zoomOut() {
        guard let state = canvasState else { return }
        state.zoomScale = max(state.zoomScale / 1.25, 0.1)
        setNeedsDisplay(bounds)
    }

    func activateTemporaryPanMode() {
        isTemporaryPanMode = true
        NSCursor.openHand.set()
    }

    override func keyUp(with event: NSEvent) {
        if event.charactersIgnoringModifiers == " " {
            isTemporaryPanMode = false
            isPanning = false
            NSCursor.arrow.set()
        }
    }

    // MARK: - Scroll (zoom + pan)

    override func scrollWheel(with event: NSEvent) {
        guard let state = canvasState else { return }

        if event.modifierFlags.contains(.option) || event.modifierFlags.contains(.command) {
            // Option/Cmd + scroll = zoom
            let zoomDelta = event.scrollingDeltaY * 0.01
            let newScale = state.zoomScale * (1.0 + zoomDelta)
            state.zoomScale = min(max(newScale, 0.1), 20.0)
        } else {
            // Regular scroll = pan
            state.panOffset.x += event.scrollingDeltaX
            state.panOffset.y -= event.scrollingDeltaY  // Flip Y for natural scrolling
        }
        setNeedsDisplay(bounds)
    }

    override func magnify(with event: NSEvent) {
        guard let state = canvasState else { return }
        let newScale = state.zoomScale * (1.0 + event.magnification)
        state.zoomScale = min(max(newScale, 0.1), 20.0)
        setNeedsDisplay(bounds)
    }

    // MARK: - Mouse / Tablet Events

    override func mouseDown(with event: NSEvent) {
        guard let state = canvasState else { return }

        if isTemporaryPanMode || state.currentTool is PanTool {
            isPanning = true
            lastPanPoint = event.locationInWindow
            NSCursor.closedHand.set()
            return
        }

        let point = makeStrokePoint(from: event)
        state.currentTool.handleMouseDown(at: point, canvas: state)
        setNeedsDisplay(bounds)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let state = canvasState else { return }

        if isPanning {
            let current = event.locationInWindow
            let dx = current.x - lastPanPoint.x
            let dy = current.y - lastPanPoint.y
            state.panOffset.x += dx
            state.panOffset.y += dy
            lastPanPoint = current
            setNeedsDisplay(bounds)
            return
        }

        let point = makeStrokePoint(from: event)
        state.currentTool.handleMouseDragged(at: point, canvas: state)
        setNeedsDisplay(bounds)
    }

    override func mouseUp(with event: NSEvent) {
        guard let state = canvasState else { return }

        if isPanning {
            isPanning = false
            if isTemporaryPanMode {
                NSCursor.openHand.set()
            } else {
                NSCursor.arrow.set()
            }
            return
        }

        let point = makeStrokePoint(from: event)
        state.currentTool.handleMouseUp(at: point, canvas: state)
        setNeedsDisplay(bounds)
    }

    // MARK: - Tablet-specific events (S Pen pressure/tilt via CGTabletEvent)

    override func tabletPoint(with event: NSEvent) {
        // Tablet events are also delivered as mouse events with pressure
        // handled in mouseDown/Dragged/Up
    }

    // MARK: - Helpers

    private func makeStrokePoint(from event: NSEvent) -> StrokePoint {
        let locationInView = convert(event.locationInWindow, from: nil)
        let canvasPoint = canvasState?.screenToCanvas(locationInView, viewSize: bounds.size) ?? locationInView

        // Get tablet pressure/tilt (0.0 if not a tablet event)
        let pressure: CGFloat
        let tiltX: CGFloat
        let tiltY: CGFloat

        if event.subtype == .tabletPoint || event.type == .tabletPoint {
            pressure = CGFloat(event.pressure)
            tiltX = CGFloat(event.tilt.x)
            tiltY = CGFloat(event.tilt.y)
        } else {
            pressure = 1.0  // Mouse click = full pressure
            tiltX = 0.0
            tiltY = 0.0
        }

        return StrokePoint(
            position: canvasPoint,
            pressure: pressure,
            tiltX: tiltX,
            tiltY: tiltY,
            timestamp: event.timestamp
        )
    }
}
