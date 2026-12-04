#if os(iOS)
import PencilKit
import SwiftUI
import UIKit

/// Native iPadOS PencilKit canvas supporting Apple Pencil pressure/tilt/azimuth,
/// `PKToolPicker`, `UIPencilInteraction` double-tap switching, hover preview, and
/// `PKDrawing` persistence per notebook layer.
public struct PencilKitCanvasRepresentable: UIViewRepresentable {
    @Binding public var drawingData: Data
    public var isInteractive: Bool
    public var pencilOnlyDraws: Bool
    public var showSystemToolPicker: Bool
    public var onDrawingCommitted: (Data) -> Void
    public var onDoubleTapPencil: () -> Void

    public init(
        drawingData: Binding<Data>,
        isInteractive: Bool,
        pencilOnlyDraws: Bool,
        showSystemToolPicker: Bool,
        onDrawingCommitted: @escaping (Data) -> Void,
        onDoubleTapPencil: @escaping () -> Void
    ) {
        self._drawingData = drawingData
        self.isInteractive = isInteractive
        self.pencilOnlyDraws = pencilOnlyDraws
        self.showSystemToolPicker = showSystemToolPicker
        self.onDrawingCommitted = onDrawingCommitted
        self.onDoubleTapPencil = onDoubleTapPencil
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    public func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.drawingPolicy = pencilOnlyDraws ? .pencilOnly : .anyInput
        canvas.delegate = context.coordinator

        if !drawingData.isEmpty, let decoded = try? PKDrawing(data: drawingData) {
            canvas.drawing = decoded
        }

        let pencilInteraction = UIPencilInteraction()
        pencilInteraction.delegate = context.coordinator
        canvas.addInteraction(pencilInteraction)

        context.coordinator.canvasView = canvas
        context.coordinator.syncToolPicker(visible: showSystemToolPicker && isInteractive)
        return canvas
    }

    public func updateUIView(_ canvas: PKCanvasView, context: Context) {
        context.coordinator.parent = self
        canvas.isUserInteractionEnabled = isInteractive
        canvas.drawingPolicy = pencilOnlyDraws ? .pencilOnly : .anyInput

        if !context.coordinator.isApplyingLocalEdit {
            if drawingData.isEmpty {
                if !canvas.drawing.strokes.isEmpty {
                    canvas.drawing = PKDrawing()
                }
            } else if let decoded = try? PKDrawing(data: drawingData),
                      decoded.dataRepresentation() != canvas.drawing.dataRepresentation() {
                canvas.drawing = decoded
            }
        }
        context.coordinator.syncToolPicker(visible: showSystemToolPicker && isInteractive)
    }

    public final class Coordinator: NSObject, PKCanvasViewDelegate, UIPencilInteractionDelegate {
        public var parent: PencilKitCanvasRepresentable
        public weak var canvasView: PKCanvasView?
        public var isApplyingLocalEdit = false
        private lazy var toolPicker = PKToolPicker()

        init(parent: PencilKitCanvasRepresentable) {
            self.parent = parent
        }

        public func syncToolPicker(visible: Bool) {
            guard let canvasView else { return }
            toolPicker.addObserver(canvasView)
            toolPicker.setVisible(visible, forFirstResponder: canvasView)
            if visible {
                DispatchQueue.main.async {
                    if canvasView.window != nil && !canvasView.isFirstResponder {
                        canvasView.becomeFirstResponder()
                    }
                }
            }
        }

        public func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            isApplyingLocalEdit = true
            let data = canvasView.drawing.dataRepresentation()
            parent.drawingData = data
            parent.onDrawingCommitted(data)
            isApplyingLocalEdit = false
        }

        public func pencilInteractionDidTap(_ interaction: UIPencilInteraction) {
            parent.onDoubleTapPencil()
        }
    }
}

/// Low-latency Apple Pencil & touch capture surface for Visualizer world-space ink & laser.
/// When `isEnabled == false` (or finger touch while `pencilOnlyDraws == true`), hitTest returns nil
/// so underlying SwiftUI canvas gestures (pan/zoom/tap nodes/cells) stay unobstructed.
public struct IPadInkInputCaptureView: UIViewRepresentable {
    public var isEnabled: Bool
    public var pencilOnlyDraws: Bool
    public var isDirectInkTool: Bool
    public var liveStrokeColor: CGColor
    public var liveStrokeWidth: CGFloat
    public var liveStrokeOpacity: Float
    public var onDirectStrokeCommitted: ([(CGPoint, Double, TimeInterval)]) -> Void
    public var onHoverChanged: (CGPoint?) -> Void
    public var onPointerBegan: (CGPoint, Double) -> Void
    public var onPointerMoved: (CGPoint, Double) -> Void
    public var onPointerEnded: () -> Void
    public var onDoubleTapPencil: () -> Void

    public init(
        isEnabled: Bool,
        pencilOnlyDraws: Bool,
        isDirectInkTool: Bool = false,
        liveStrokeColor: CGColor = UIColor.white.cgColor,
        liveStrokeWidth: CGFloat = 4,
        liveStrokeOpacity: Float = 1,
        onDirectStrokeCommitted: @escaping ([(CGPoint, Double, TimeInterval)]) -> Void = { _ in },
        onHoverChanged: @escaping (CGPoint?) -> Void,
        onPointerBegan: @escaping (CGPoint, Double) -> Void,
        onPointerMoved: @escaping (CGPoint, Double) -> Void,
        onPointerEnded: @escaping () -> Void,
        onDoubleTapPencil: @escaping () -> Void
    ) {
        self.isEnabled = isEnabled
        self.pencilOnlyDraws = pencilOnlyDraws
        self.isDirectInkTool = isDirectInkTool
        self.liveStrokeColor = liveStrokeColor
        self.liveStrokeWidth = liveStrokeWidth
        self.liveStrokeOpacity = liveStrokeOpacity
        self.onDirectStrokeCommitted = onDirectStrokeCommitted
        self.onHoverChanged = onHoverChanged
        self.onPointerBegan = onPointerBegan
        self.onPointerMoved = onPointerMoved
        self.onPointerEnded = onPointerEnded
        self.onDoubleTapPencil = onDoubleTapPencil
    }

    public func makeUIView(context: Context) -> CaptureUIView {
        let view = CaptureUIView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = false
        view.setupLiveLayer()
        let hover = UIHoverGestureRecognizer(target: view, action: #selector(CaptureUIView.handleHover(_:)))
        view.addGestureRecognizer(hover)

        let pencilInteraction = UIPencilInteraction()
        pencilInteraction.delegate = context.coordinator
        view.addInteraction(pencilInteraction)
        return view
    }

    public func updateUIView(_ uiView: CaptureUIView, context: Context) {
        context.coordinator.parent = self
        uiView.isEnabled = isEnabled
        uiView.pencilOnlyDraws = pencilOnlyDraws
        uiView.isDirectInkTool = isDirectInkTool
        uiView.applyLiveBrush(color: liveStrokeColor, width: liveStrokeWidth, opacity: liveStrokeOpacity)
        uiView.onDirectStrokeCommitted = onDirectStrokeCommitted
        uiView.onHoverChanged = onHoverChanged
        uiView.onPointerBegan = onPointerBegan
        uiView.onPointerMoved = onPointerMoved
        uiView.onPointerEnded = onPointerEnded
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    public final class Coordinator: NSObject, UIPencilInteractionDelegate {
        var parent: IPadInkInputCaptureView
        init(parent: IPadInkInputCaptureView) { self.parent = parent }
        public func pencilInteractionDidTap(_ interaction: UIPencilInteraction) {
            parent.onDoubleTapPencil()
        }
    }

    public final class CaptureUIView: UIView {
        var isEnabled: Bool = false
        var pencilOnlyDraws: Bool = false
        var isDirectInkTool: Bool = false
        var onDirectStrokeCommitted: (([(CGPoint, Double, TimeInterval)]) -> Void)?
        var onHoverChanged: ((CGPoint?) -> Void)?
        var onPointerBegan: ((CGPoint, Double) -> Void)?
        var onPointerMoved: ((CGPoint, Double) -> Void)?
        var onPointerEnded: (() -> Void)?

        private let liveStrokeLayer = CAShapeLayer()
        private var isDrawingDirect = false
        private var directSamples: [(CGPoint, Double, TimeInterval)] = []
        private var smoothPath = CGMutablePath()

        func setupLiveLayer() {
            liveStrokeLayer.fillColor = nil
            liveStrokeLayer.lineCap = .round
            liveStrokeLayer.lineJoin = .round
            liveStrokeLayer.contentsScale = UIScreen.main.scale
            layer.addSublayer(liveStrokeLayer)
        }

        override public func layoutSubviews() {
            super.layoutSubviews()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            liveStrokeLayer.frame = bounds
            CATransaction.commit()
        }

        func applyLiveBrush(color: CGColor, width: CGFloat, opacity: Float) {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            liveStrokeLayer.strokeColor = color
            liveStrokeLayer.lineWidth = width
            liveStrokeLayer.opacity = opacity
            CATransaction.commit()
        }

        override public func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            guard isEnabled else { return false }
            if pencilOnlyDraws, let touches = event?.allTouches, !touches.isEmpty {
                return touches.contains(where: { $0.type == .pencil })
            }
            return true
        }

        @objc func handleHover(_ recognizer: UIHoverGestureRecognizer) {
            switch recognizer.state {
            case .began, .changed:
                onHoverChanged?(recognizer.location(in: self))
            default:
                onHoverChanged?(nil)
            }
        }

        private func normalizedForce(_ touch: UITouch) -> Double {
            guard touch.maximumPossibleForce > 0 else { return 0.5 }
            return min(1.0, max(0.15, Double(touch.force / touch.maximumPossibleForce)))
        }

        override public func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard isEnabled, let touch = touches.first else { return }
            if pencilOnlyDraws && touch.type != .pencil { return }
            let pt = touch.preciseLocation(in: self)
            let force = normalizedForce(touch)
            if isDirectInkTool {
                isDrawingDirect = true
                directSamples.removeAll(keepingCapacity: true)
                directSamples.reserveCapacity(128)
                directSamples.append((pt, force, Date().timeIntervalSinceReferenceDate))
                smoothPath = CGMutablePath()
                smoothPath.move(to: pt)
                smoothPath.addLine(to: CGPoint(x: pt.x + 0.15, y: pt.y))
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                liveStrokeLayer.path = smoothPath
                CATransaction.commit()
            } else {
                onPointerBegan?(pt, force)
            }
        }

        override public func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard isEnabled, let touch = touches.first else { return }
            if pencilOnlyDraws && touch.type != .pencil { return }
            let coalesced = event?.coalescedTouches(for: touch) ?? [touch]
            if isDrawingDirect {
                let now = Date().timeIntervalSinceReferenceDate
                for sample in coalesced {
                    let pt = sample.preciseLocation(in: self)
                    if let last = directSamples.last {
                        let dx = pt.x - last.0.x
                        let dy = pt.y - last.0.y
                        if dx * dx + dy * dy < 0.36 { continue }
                    }
                    directSamples.append((pt, normalizedForce(sample), now))
                    let count = directSamples.count
                    if count == 2 {
                        let p0 = directSamples[0].0
                        let p1 = directSamples[1].0
                        let mid = CGPoint(x: (p0.x + p1.x) * 0.5, y: (p0.y + p1.y) * 0.5)
                        smoothPath = CGMutablePath()
                        smoothPath.move(to: p0)
                        smoothPath.addLine(to: mid)
                    } else if count >= 3 {
                        let prev = directSamples[count - 2].0
                        let curr = directSamples[count - 1].0
                        let mid = CGPoint(x: (prev.x + curr.x) * 0.5, y: (prev.y + curr.y) * 0.5)
                        smoothPath.addQuadCurve(to: mid, control: prev)
                    }
                }
                let display = smoothPath.mutableCopy() ?? smoothPath
                if let lastPt = directSamples.last?.0 {
                    display.addLine(to: lastPt)
                }
                // Append Apple Pencil predicted touches to live display path for true 0ms feel!
                if let predicted = event?.predictedTouches(for: touch) {
                    for p in predicted {
                        display.addLine(to: p.preciseLocation(in: self))
                    }
                }
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                liveStrokeLayer.path = display
                CATransaction.commit()
            } else {
                for sample in coalesced {
                    onPointerMoved?(sample.preciseLocation(in: self), normalizedForce(sample))
                }
            }
        }

        override public func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            if isDrawingDirect {
                isDrawingDirect = false
                let finished = directSamples
                directSamples.removeAll(keepingCapacity: true)
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                liveStrokeLayer.path = nil
                CATransaction.commit()
                if !finished.isEmpty {
                    onDirectStrokeCommitted?(finished)
                }
            } else {
                onPointerEnded?()
            }
        }

        override public func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            touchesEnded(touches, with: event)
        }
    }
}
#endif
