#if os(iOS)
import PencilKit
import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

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

/// Low-latency Apple Pencil & touch capture surface for Visualizer & Notebook world-space ink & laser.
/// Uses an immediate-recognition `UIGestureRecognizer` + hardware `CAShapeLayer` live stroke & hover ring
/// so ancestor SwiftUI pan/zoom gestures never delay or cancel handwriting, and palm rests never stall Apple Pencil.
public struct IPadInkInputCaptureView: UIViewRepresentable {
    public var isEnabled: Bool
    public var pencilOnlyDraws: Bool
    public var brushStyle: LiveInkBrushStyle
    public var onDirectStrokeCommitted: ([RawInkCaptureSample]) -> Void
    public var onPointerBegan: (CGPoint, Double) -> Void
    public var onPointerMoved: (CGPoint, Double) -> Void
    public var onPointerEnded: () -> Void
    public var onDoubleTapPencil: () -> Void

    public init(
        isEnabled: Bool,
        pencilOnlyDraws: Bool,
        brushStyle: LiveInkBrushStyle,
        onDirectStrokeCommitted: @escaping ([RawInkCaptureSample]) -> Void = { _ in },
        onPointerBegan: @escaping (CGPoint, Double) -> Void,
        onPointerMoved: @escaping (CGPoint, Double) -> Void,
        onPointerEnded: @escaping () -> Void,
        onDoubleTapPencil: @escaping () -> Void
    ) {
        self.isEnabled = isEnabled
        self.pencilOnlyDraws = pencilOnlyDraws
        self.brushStyle = brushStyle
        self.onDirectStrokeCommitted = onDirectStrokeCommitted
        self.onPointerBegan = onPointerBegan
        self.onPointerMoved = onPointerMoved
        self.onPointerEnded = onPointerEnded
        self.onDoubleTapPencil = onDoubleTapPencil
    }

    public func makeUIView(context: Context) -> CaptureUIView {
        let view = CaptureUIView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = true
        view.setupLayers()

        let inkRecognizer = ImmediateInkGestureRecognizer(ownerView: view)
        inkRecognizer.delegate = view
        view.addGestureRecognizer(inkRecognizer)

        let hover = UIHoverGestureRecognizer(target: view, action: #selector(CaptureUIView.handleHover(_:)))
        hover.delegate = view
        view.addGestureRecognizer(hover)

        let pencilInteraction = UIPencilInteraction()
        pencilInteraction.delegate = context.coordinator
        view.addInteraction(pencilInteraction)
        return view
    }

    public func updateUIView(_ uiView: CaptureUIView, context: Context) {
        context.coordinator.parent = self
        uiView.isEnabled = isEnabled
        uiView.isUserInteractionEnabled = isEnabled
        uiView.pencilOnlyDraws = pencilOnlyDraws
        uiView.applyBrushStyle(brushStyle)
        if !isEnabled {
            uiView.hideHoverAndClearLiveStroke()
        }
        uiView.onDirectStrokeCommitted = onDirectStrokeCommitted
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

    /// Zero-delay gesture recognizer that claims pen/finger drawing immediately on touch down,
    /// preventing ancestor SwiftUI `DragGesture` / `MagnifyGesture` / `ScrollView` from cancelling strokes.
    public final class ImmediateInkGestureRecognizer: UIGestureRecognizer {
        weak var ownerView: CaptureUIView?
        private var activeTouch: UITouch?

        init(ownerView: CaptureUIView) {
            self.ownerView = ownerView
            super.init(target: nil, action: nil)
            delaysTouchesBegan = false
            delaysTouchesEnded = false
            cancelsTouchesInView = true
            requiresExclusiveTouchType = false
        }

        override public func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool {
            !(preventedGestureRecognizer is UIHoverGestureRecognizer)
        }

        override public func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool {
            false
        }

        override public func shouldRequireFailure(of otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            false
        }

        override public func shouldBeRequiredToFail(by otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            false
        }

        override public func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let owner = ownerView, owner.isEnabled else {
                state = .failed
                return
            }

            if activeTouch == nil {
                let chosen: UITouch?
                if owner.pencilOnlyDraws {
                    chosen = touches.first(where: { $0.type == .pencil })
                } else {
                    chosen = touches.first(where: { $0.type == .pencil }) ?? touches.first
                }
                guard let touch = chosen else {
                    if owner.pencilOnlyDraws, event.allTouches?.contains(where: { $0.type == .pencil }) != true {
                        state = .failed
                    }
                    return
                }
                activeTouch = touch
                state = .began
                owner.handleStrokeBegan(touch: touch)
            }
        }

        override public func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let active = activeTouch, touches.contains(active), let owner = ownerView else { return }
            state = .changed
            owner.handleStrokeMoved(touch: active, event: event)
        }

        override public func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let active = activeTouch, touches.contains(active), let owner = ownerView else { return }
            activeTouch = nil
            state = .ended
            owner.handleStrokeEnded(touch: active)
        }

        override public func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let active = activeTouch, touches.contains(active), let owner = ownerView else { return }
            activeTouch = nil
            state = .cancelled
            owner.handleStrokeEnded(touch: active)
        }

        override public func reset() {
            activeTouch = nil
            super.reset()
        }
    }

    public final class CaptureUIView: UIView, UIGestureRecognizerDelegate {
        var isEnabled: Bool = false
        var pencilOnlyDraws: Bool = false
        var brushStyle: LiveInkBrushStyle = LiveInkBrushStyle(
            isDirectInkTool: false,
            isEraser: false,
            isLaser: false,
            strokeColor: UIColor.white.cgColor,
            lineWidth: 4,
            opacity: 1,
            hoverRadius: 4,
            hoverRingColor: UIColor.white.cgColor
        )
        var onDirectStrokeCommitted: (([RawInkCaptureSample]) -> Void)?
        var onPointerBegan: ((CGPoint, Double) -> Void)?
        var onPointerMoved: ((CGPoint, Double) -> Void)?
        var onPointerEnded: (() -> Void)?

        private let liveStrokeLayer = CAShapeLayer()
        private let hoverRingLayer = CAShapeLayer()
        private var isDrawingDirect = false
        private var rawSamples: [RawInkCaptureSample] = []
        private var smoothPath = CGMutablePath()

        func setupLayers() {
            layer.masksToBounds = true
            let scale = traitCollection.displayScale > 0 ? traitCollection.displayScale : 2.0

            liveStrokeLayer.fillColor = nil
            liveStrokeLayer.lineCap = .round
            liveStrokeLayer.lineJoin = .round
            liveStrokeLayer.contentsScale = scale
            layer.addSublayer(liveStrokeLayer)

            hoverRingLayer.fillColor = nil
            hoverRingLayer.lineWidth = 1.4
            hoverRingLayer.isHidden = true
            hoverRingLayer.contentsScale = scale
            layer.addSublayer(hoverRingLayer)
        }

        override public func layoutSubviews() {
            super.layoutSubviews()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            liveStrokeLayer.frame = bounds
            hoverRingLayer.frame = bounds
            CATransaction.commit()
        }

        func applyBrushStyle(_ style: LiveInkBrushStyle) {
            guard style != brushStyle else { return }
            brushStyle = style
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            liveStrokeLayer.strokeColor = style.strokeColor
            liveStrokeLayer.lineWidth = style.lineWidth
            liveStrokeLayer.opacity = style.opacity
            hoverRingLayer.strokeColor = style.hoverRingColor
            if style.isLaser {
                hoverRingLayer.fillColor = style.hoverRingColor
                hoverRingLayer.lineWidth = 0
            } else {
                hoverRingLayer.fillColor = nil
                hoverRingLayer.lineWidth = style.isEraser ? 1.5 : 1.2
            }
            CATransaction.commit()
        }

        func hideHoverAndClearLiveStroke() {
            isDrawingDirect = false
            rawSamples.removeAll(keepingCapacity: true)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            liveStrokeLayer.path = nil
            hoverRingLayer.isHidden = true
            CATransaction.commit()
        }

        override public func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            guard isEnabled, bounds.contains(point) else { return false }
            if pencilOnlyDraws, let touches = event?.allTouches, !touches.isEmpty {
                return touches.contains(where: { $0.type == .pencil })
            }
            return true
        }

        override public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            isEnabled
        }

        public func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            gestureRecognizer is UIHoverGestureRecognizer || otherGestureRecognizer is UIHoverGestureRecognizer
        }

        private func updateHoverRing(at pt: CGPoint?) {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            guard isEnabled, !isDrawingDirect, let pt else {
                hoverRingLayer.isHidden = true
                CATransaction.commit()
                return
            }
            let r = max(2.5, brushStyle.hoverRadius)
            hoverRingLayer.isHidden = false
            hoverRingLayer.path = CGPath(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2), transform: nil)
            CATransaction.commit()
        }

        @objc func handleHover(_ recognizer: UIHoverGestureRecognizer) {
            switch recognizer.state {
            case .began, .changed:
                updateHoverRing(at: isEnabled ? recognizer.location(in: self) : nil)
            default:
                updateHoverRing(at: nil)
            }
        }

        private func normalizedForce(_ touch: UITouch) -> Double {
            guard touch.maximumPossibleForce > 0 else { return 0.5 }
            return min(1.0, max(0.15, Double(touch.force / touch.maximumPossibleForce)))
        }

        func handleStrokeBegan(touch: UITouch) {
            guard isEnabled else { return }
            let pt = touch.preciseLocation(in: self)
            let force = normalizedForce(touch)
            updateHoverRing(at: nil)

            if brushStyle.isDirectInkTool {
                isDrawingDirect = true
                rawSamples.removeAll(keepingCapacity: true)
                rawSamples.reserveCapacity(128)
                rawSamples.append(RawInkCaptureSample(screenPoint: pt, force: force, timestamp: Date().timeIntervalSinceReferenceDate))
                smoothPath = CGMutablePath()
                smoothPath.move(to: pt)
                smoothPath.addLine(to: CGPoint(x: pt.x + 0.15, y: pt.y))
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                liveStrokeLayer.strokeColor = brushStyle.strokeColor
                liveStrokeLayer.lineWidth = brushStyle.lineWidth
                liveStrokeLayer.opacity = brushStyle.opacity
                liveStrokeLayer.path = smoothPath
                CATransaction.commit()
            } else {
                onPointerBegan?(pt, force)
            }
        }

        func handleStrokeMoved(touch: UITouch, event: UIEvent) {
            guard isEnabled else { return }
            let coalesced = event.coalescedTouches(for: touch) ?? [touch]
            if isDrawingDirect {
                let now = Date().timeIntervalSinceReferenceDate
                for sample in coalesced {
                    let pt = sample.preciseLocation(in: self)
                    if let last = rawSamples.last {
                        let dx = pt.x - last.screenPoint.x
                        let dy = pt.y - last.screenPoint.y
                        if dx * dx + dy * dy < 0.36 { continue }
                    }
                    rawSamples.append(RawInkCaptureSample(screenPoint: pt, force: normalizedForce(sample), timestamp: now))
                    let count = rawSamples.count
                    if count == 2 {
                        let p0 = rawSamples[0].screenPoint
                        let p1 = rawSamples[1].screenPoint
                        let mid = CGPoint(x: (p0.x + p1.x) * 0.5, y: (p0.y + p1.y) * 0.5)
                        smoothPath = CGMutablePath()
                        smoothPath.move(to: p0)
                        smoothPath.addLine(to: mid)
                    } else if count >= 3 {
                        let prev = rawSamples[count - 2].screenPoint
                        let curr = rawSamples[count - 1].screenPoint
                        let mid = CGPoint(x: (prev.x + curr.x) * 0.5, y: (prev.y + curr.y) * 0.5)
                        smoothPath.addQuadCurve(to: mid, control: prev)
                    }
                }
                let display = smoothPath.mutableCopy() ?? smoothPath
                if let lastPt = rawSamples.last?.screenPoint {
                    display.addLine(to: lastPt)
                }
                if let predicted = event.predictedTouches(for: touch) {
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

        func handleStrokeEnded(touch: UITouch) {
            if isDrawingDirect {
                isDrawingDirect = false
                let finished = rawSamples
                rawSamples.removeAll(keepingCapacity: true)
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
    }
}
#endif
