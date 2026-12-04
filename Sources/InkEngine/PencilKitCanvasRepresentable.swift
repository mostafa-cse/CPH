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
    public var committedRevision: Int
    public var onDirectStrokeCommitted: ([RawInkCaptureSample]) -> Void
    public var onPointerBegan: (CGPoint, Double) -> Void
    public var onPointerMoved: (CGPoint, Double) -> Void
    public var onPointerEnded: () -> Void
    public var onDoubleTapPencil: () -> Void
    public var onPencilActivityChanged: (Bool) -> Void
    public var onScrollPan: ((CGSize) -> Void)?
    public var onScrollPanEnded: (() -> Void)?
    public var onScrollZoom: ((CGFloat, CGPoint) -> Void)?

    public init(
        isEnabled: Bool,
        pencilOnlyDraws: Bool,
        brushStyle: LiveInkBrushStyle,
        committedRevision: Int = 0,
        onDirectStrokeCommitted: @escaping ([RawInkCaptureSample]) -> Void = { _ in },
        onPointerBegan: @escaping (CGPoint, Double) -> Void,
        onPointerMoved: @escaping (CGPoint, Double) -> Void,
        onPointerEnded: @escaping () -> Void,
        onDoubleTapPencil: @escaping () -> Void,
        onPencilActivityChanged: @escaping (Bool) -> Void = { _ in },
        onScrollPan: ((CGSize) -> Void)? = nil,
        onScrollPanEnded: (() -> Void)? = nil,
        onScrollZoom: ((CGFloat, CGPoint) -> Void)? = nil
    ) {
        self.isEnabled = isEnabled
        self.pencilOnlyDraws = pencilOnlyDraws
        self.brushStyle = brushStyle
        self.committedRevision = committedRevision
        self.onDirectStrokeCommitted = onDirectStrokeCommitted
        self.onPointerBegan = onPointerBegan
        self.onPointerMoved = onPointerMoved
        self.onPointerEnded = onPointerEnded
        self.onDoubleTapPencil = onDoubleTapPencil
        self.onPencilActivityChanged = onPencilActivityChanged
        self.onScrollPan = onScrollPan
        self.onScrollPanEnded = onScrollPanEnded
        self.onScrollZoom = onScrollZoom
    }

    public func makeUIView(context: Context) -> CaptureUIView {
        let view = CaptureUIView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = true
        view.setupLayers()

        let inkRecognizer = ImmediateInkGestureRecognizer(ownerView: view)
        inkRecognizer.delegate = view
        view.inkRecognizer = inkRecognizer
        view.addGestureRecognizer(inkRecognizer)

        let directType = NSNumber(value: UITouch.TouchType.direct.rawValue)

        let pan = UIPanGestureRecognizer(target: view, action: #selector(CaptureUIView.handlePan(_:)))
        pan.allowedTouchTypes = [directType]
        pan.minimumNumberOfTouches = pencilOnlyDraws ? 1 : 2
        pan.maximumNumberOfTouches = 2
        pan.delaysTouchesBegan = false
        pan.delaysTouchesEnded = false
        pan.cancelsTouchesInView = false
        pan.delegate = view
        view.panRecognizer = pan
        view.addGestureRecognizer(pan)

        let pinch = UIPinchGestureRecognizer(target: view, action: #selector(CaptureUIView.handlePinch(_:)))
        pinch.allowedTouchTypes = [directType]
        pinch.delaysTouchesBegan = false
        pinch.delaysTouchesEnded = false
        pinch.cancelsTouchesInView = false
        pinch.delegate = view
        view.pinchRecognizer = pinch
        view.addGestureRecognizer(pinch)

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
        uiView.panRecognizer?.minimumNumberOfTouches = pencilOnlyDraws ? 1 : 2
        uiView.applyBrushStyle(brushStyle)
        uiView.reconcileCommittedRevision(committedRevision)
        if !isEnabled {
            uiView.hideHoverAndClearLiveStroke()
        }
        uiView.onDirectStrokeCommitted = onDirectStrokeCommitted
        uiView.onPointerBegan = onPointerBegan
        uiView.onPointerMoved = onPointerMoved
        uiView.onPointerEnded = onPointerEnded
        uiView.onPencilActivityChanged = onPencilActivityChanged
        uiView.onScrollPan = onScrollPan
        uiView.onScrollPanEnded = onScrollPanEnded
        uiView.onScrollZoom = onScrollZoom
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

    /// Zero-delay Noteful-style gesture recognizer:
    /// - Apple Pencil (`.pencil`) begins immediately at 0ms and always preempts hand touches.
    /// - Palm/wrist touches (`majorRadius > 16`, multi-touch, or non-pencil in Pencil Only mode) are ignored
    ///   without transitioning to `.failed`, so resting your hand never blocks Apple Pencil.
    /// - When Draw-with-Finger is enabled (`pencilOnlyDraws == false`), brief single-finger confirmation
    ///   (hold >= 80ms or drag >= 8pt) prevents stray palm/wrist scribbles while keeping intentional writing smooth.
    public final class ImmediateInkGestureRecognizer: UIGestureRecognizer {
        weak var ownerView: CaptureUIView?
        private var activeTouch: UITouch?
        private var isPendingFingerConfirm = false
        private var pendingStartPoint: CGPoint = .zero
        private var pendingStartTime: TimeInterval = 0
        private var pendingForce: Double = 0.5
        private var activeStartPoint: CGPoint = .zero
        private var activeMaxTravel: CGFloat = 0

        init(ownerView: CaptureUIView) {
            self.ownerView = ownerView
            super.init(target: nil, action: nil)
            delaysTouchesBegan = false
            delaysTouchesEnded = false
            cancelsTouchesInView = true
            requiresExclusiveTouchType = false
        }

        override public func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool {
            if preventedGestureRecognizer is UIHoverGestureRecognizer {
                return false
            }
            if let owner = ownerView,
               (preventedGestureRecognizer === owner.panRecognizer || preventedGestureRecognizer === owner.pinchRecognizer),
               activeTouch?.type == .pencil {
                return false
            }
            return true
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

        private func isLikelyPalm(_ touch: UITouch, in view: UIView) -> Bool {
            if touch.type == .pencil { return false }
            if touch.majorRadius > 16.0 { return true }
            return false
        }

        private func directTouchCount(in event: UIEvent) -> Int {
            event.allTouches?.reduce(into: 0) { count, t in
                if t.type == .direct && t.phase != .ended && t.phase != .cancelled {
                    count += 1
                }
            } ?? 0
        }

        override public func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let owner = ownerView, owner.isEnabled else {
                state = .failed
                return
            }

            let now = Date().timeIntervalSinceReferenceDate

            // 1. Apple Pencil always gets immediate 0ms priority and preempts any hand/finger touch.
            if let pencilTouch = touches.first(where: { $0.type == .pencil }) {
                for t in touches where t !== pencilTouch {
                    ignore(t, for: event)
                }
                if let prev = activeTouch, prev !== pencilTouch {
                    if prev.type != .pencil {
                        if isPendingFingerConfirm {
                            isPendingFingerConfirm = false
                        } else if activeMaxTravel < 28.0 {
                            owner.abortActiveDirectStroke()
                        } else {
                            owner.handleStrokeEnded(touch: prev)
                        }
                        ignore(prev, for: event)
                        activeTouch = nil
                    } else {
                        return
                    }
                }
                activeTouch = pencilTouch
                isPendingFingerConfirm = false
                activeStartPoint = pencilTouch.preciseLocation(in: owner)
                activeMaxTravel = 0
                owner.lastPencilTouchTime = now
                owner.lastPencilLocation = activeStartPoint
                owner.notifyPencilActivity(true)
                state = .began
                owner.handleStrokeBegan(touch: pencilTouch)
                return
            }

            // 2. Non-pencil touches: ignore cleanly (never set `.failed` so Pencil is never locked out!).
            if owner.pencilOnlyDraws {
                for t in touches { ignore(t, for: event) }
                return
            }

            // 3. Draw-with-Finger enabled: reject if Pencil is active, just lifted (< 0.65s), multi-touch, or palm-sized.
            if activeTouch != nil {
                for t in touches { ignore(t, for: event) }
                return
            }
            if (now - owner.lastPencilTouchTime) < 0.65 || directTouchCount(in: event) > 1 {
                for t in touches { ignore(t, for: event) }
                return
            }

            let candidate = touches.first(where: { !isLikelyPalm($0, in: owner) })
            for t in touches where t !== candidate {
                ignore(t, for: event)
            }
            guard let fingerTouch = candidate else { return }

            activeTouch = fingerTouch
            activeStartPoint = fingerTouch.preciseLocation(in: owner)
            activeMaxTravel = 0
            if owner.brushStyle.isDirectInkTool {
                // Noteful-style brief intentional confirmation before committing finger ink
                isPendingFingerConfirm = true
                pendingStartPoint = activeStartPoint
                pendingStartTime = now
                pendingForce = owner.normalizedForce(fingerTouch)
            } else {
                isPendingFingerConfirm = false
                state = .began
                owner.handleStrokeBegan(touch: fingerTouch)
            }
        }

        override public func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let active = activeTouch, touches.contains(active), let owner = ownerView else { return }
            let pt = active.preciseLocation(in: owner)
            activeMaxTravel = max(activeMaxTravel, hypot(pt.x - activeStartPoint.x, pt.y - activeStartPoint.y))

            if active.type == .pencil {
                owner.lastPencilTouchTime = Date().timeIntervalSinceReferenceDate
                owner.lastPencilLocation = pt
                state = .changed
                owner.handleStrokeMoved(touch: active, event: event)
                return
            }

            // Reject mid-stroke if palm expands or a second direct touch lands (pinch/palm rest)
            if isLikelyPalm(active, in: owner) || directTouchCount(in: event) > 1 {
                if isPendingFingerConfirm {
                    isPendingFingerConfirm = false
                } else if activeMaxTravel < 28.0 {
                    owner.abortActiveDirectStroke()
                } else {
                    owner.handleStrokeEnded(touch: active)
                }
                ignore(active, for: event)
                activeTouch = nil
                state = .cancelled
                return
            }

            if isPendingFingerConfirm {
                let now = Date().timeIntervalSinceReferenceDate
                let dist = hypot(pt.x - pendingStartPoint.x, pt.y - pendingStartPoint.y)
                let fineStylus = active.majorRadius <= 11.5
                let minDist: CGFloat = fineStylus ? 3.5 : 8.0
                let minDelay: TimeInterval = fineStylus ? 0.03 : 0.08
                if dist >= minDist || (now - pendingStartTime) >= minDelay {
                    isPendingFingerConfirm = false
                    state = .began
                    owner.handleStrokeBeganAt(point: pendingStartPoint, force: pendingForce, timestamp: pendingStartTime)
                    owner.handleStrokeMoved(touch: active, event: event)
                }
                return
            }

            state = .changed
            owner.handleStrokeMoved(touch: active, event: event)
        }

        override public func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let active = activeTouch, touches.contains(active), let owner = ownerView else { return }
            let wasPencil = (active.type == .pencil)
            activeTouch = nil

            if isPendingFingerConfirm {
                isPendingFingerConfirm = false
                let now = Date().timeIntervalSinceReferenceDate
                if (now - pendingStartTime) >= 0.07 {
                    state = .began
                    owner.handleStrokeBeganAt(point: pendingStartPoint, force: pendingForce, timestamp: pendingStartTime)
                    state = .ended
                    owner.handleStrokeEnded(touch: active)
                } else {
                    state = .cancelled
                }
                return
            }

            state = .ended
            owner.handleStrokeEnded(touch: active)
            if wasPencil {
                owner.lastPencilTouchTime = Date().timeIntervalSinceReferenceDate
                owner.notifyPencilActivity(false)
            }
        }

        override public func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let active = activeTouch, touches.contains(active), let owner = ownerView else { return }
            let wasPencil = (active.type == .pencil)
            activeTouch = nil

            if isPendingFingerConfirm {
                isPendingFingerConfirm = false
                state = .cancelled
                return
            }

            state = .cancelled
            owner.handleStrokeEnded(touch: active)
            if wasPencil {
                owner.lastPencilTouchTime = Date().timeIntervalSinceReferenceDate
                owner.notifyPencilActivity(false)
            }
        }

        override public func reset() {
            activeTouch = nil
            isPendingFingerConfirm = false
            ownerView?.notifyPencilActivity(false)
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
        var onPencilActivityChanged: ((Bool) -> Void)?
        var onScrollPan: ((CGSize) -> Void)?
        var onScrollPanEnded: (() -> Void)?
        var onScrollZoom: ((CGFloat, CGPoint) -> Void)?
        var lastPencilTouchTime: TimeInterval = 0
        var lastPencilLocation: CGPoint = .zero
        var isPencilTouching: Bool = false

        weak var inkRecognizer: ImmediateInkGestureRecognizer?
        weak var panRecognizer: UIPanGestureRecognizer?
        weak var pinchRecognizer: UIPinchGestureRecognizer?

        private let liveStrokeLayer = CAShapeLayer()
        private let predictedStrokeLayer = CAShapeLayer()
        private let hoverRingLayer = CAShapeLayer()
        private var pendingCommitEntries: [(revisionAtCommit: Int, layer: CAShapeLayer)] = []
        private var lastObservedCommittedRevision: Int = 0
        private var isDrawingDirect = false
        private var rawSamples: [RawInkCaptureSample] = []
        private var smoothPath = CGMutablePath()
        private var hasQuadSegment = false
        private var lastMidpoint: CGPoint = .zero

        func notifyPencilActivity(_ active: Bool) {
            isPencilTouching = active
            onPencilActivityChanged?(active)
        }

        func abortActiveDirectStroke() {
            if isDrawingDirect {
                isDrawingDirect = false
                rawSamples.removeAll(keepingCapacity: true)
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                liveStrokeLayer.path = nil
                predictedStrokeLayer.path = nil
                CATransaction.commit()
            } else {
                onPointerEnded?()
            }
        }

        func setupLayers() {
            layer.masksToBounds = true
            let scale = traitCollection.displayScale > 0 ? traitCollection.displayScale : 2.0

            liveStrokeLayer.fillColor = nil
            liveStrokeLayer.lineCap = .round
            liveStrokeLayer.lineJoin = .round
            liveStrokeLayer.contentsScale = scale
            layer.addSublayer(liveStrokeLayer)

            predictedStrokeLayer.fillColor = nil
            predictedStrokeLayer.lineCap = .round
            predictedStrokeLayer.lineJoin = .round
            predictedStrokeLayer.contentsScale = scale
            layer.addSublayer(predictedStrokeLayer)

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
            predictedStrokeLayer.frame = bounds
            hoverRingLayer.frame = bounds
            for entry in pendingCommitEntries {
                entry.layer.frame = bounds
            }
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
            predictedStrokeLayer.strokeColor = style.strokeColor
            predictedStrokeLayer.lineWidth = style.lineWidth
            predictedStrokeLayer.opacity = style.opacity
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

        func reconcileCommittedRevision(_ newRevision: Int) {
            lastObservedCommittedRevision = newRevision
            guard !pendingCommitEntries.isEmpty else { return }
            let resolved = pendingCommitEntries.filter { newRevision > $0.revisionAtCommit }
            guard !resolved.isEmpty else { return }
            pendingCommitEntries.removeAll { newRevision > $0.revisionAtCommit }
            // Keep the pending CAShapeLayer visible through the current CoreAnimation render commit
            // so SwiftUI's CommittedStrokesCanvasView is guaranteed on-screen before clearing.
            DispatchQueue.main.async {
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                for entry in resolved {
                    entry.layer.removeFromSuperlayer()
                }
                CATransaction.commit()
            }
        }

        func hideHoverAndClearLiveStroke() {
            isDrawingDirect = false
            rawSamples.removeAll(keepingCapacity: true)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            liveStrokeLayer.path = nil
            predictedStrokeLayer.path = nil
            hoverRingLayer.isHidden = true
            for entry in pendingCommitEntries {
                entry.layer.removeFromSuperlayer()
            }
            pendingCommitEntries.removeAll()
            CATransaction.commit()
        }

        override public func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            isEnabled && bounds.contains(point)
        }

        public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard isEnabled else { return false }
            if gestureRecognizer === panRecognizer || gestureRecognizer === pinchRecognizer {
                guard touch.type == .direct, touch.majorRadius <= 16.0 else { return false }
                let pt = touch.location(in: self)
                let recentPencil = isPencilTouching || (Date().timeIntervalSinceReferenceDate - lastPencilTouchTime) < 0.25
                if recentPencil {
                    let dx = pt.x - lastPencilLocation.x
                    let dy = pt.y - lastPencilLocation.y
                    if dx * dx + dy * dy < 140.0 * 140.0 {
                        return false
                    }
                }
                return true
            }
            if gestureRecognizer === inkRecognizer {
                if touch.type == .pencil { return true }
                if pencilOnlyDraws { return false }
                return touch.majorRadius <= 16.0
            }
            return true
        }

        override public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard isEnabled else { return false }
            if gestureRecognizer === panRecognizer {
                return onScrollPan != nil
            }
            if gestureRecognizer === pinchRecognizer {
                return onScrollZoom != nil
            }
            return true
        }

        public func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            if gestureRecognizer is UIHoverGestureRecognizer || otherGestureRecognizer is UIHoverGestureRecognizer {
                return true
            }
            let ownPanOrPinch = { (g: UIGestureRecognizer) in
                g === self.panRecognizer || g === self.pinchRecognizer
            }
            if ownPanOrPinch(gestureRecognizer) && ownPanOrPinch(otherGestureRecognizer) {
                return true
            }
            if (gestureRecognizer === inkRecognizer && ownPanOrPinch(otherGestureRecognizer))
                || (otherGestureRecognizer === inkRecognizer && ownPanOrPinch(gestureRecognizer)) {
                return pencilOnlyDraws || isPencilTouching
            }
            return false
        }

        @objc func handlePan(_ recognizer: UIPanGestureRecognizer) {
            guard isEnabled else { return }
            switch recognizer.state {
            case .began, .changed:
                let t = recognizer.translation(in: self)
                recognizer.setTranslation(.zero, in: self)
                if t.x != 0 || t.y != 0 {
                    if isDrawingDirect, !rawSamples.isEmpty {
                        for i in rawSamples.indices {
                            rawSamples[i].screenPoint.x += t.x
                            rawSamples[i].screenPoint.y += t.y
                        }
                        var shift = CGAffineTransform(translationX: t.x, y: t.y)
                        if let shifted = smoothPath.mutableCopy(using: &shift) {
                            smoothPath = shifted
                            lastMidpoint.x += t.x
                            lastMidpoint.y += t.y
                            CATransaction.begin()
                            CATransaction.setDisableActions(true)
                            liveStrokeLayer.path = smoothPath
                            predictedStrokeLayer.path = nil
                            CATransaction.commit()
                        }
                    }
                    if !pendingCommitEntries.isEmpty {
                        var shiftPending = CGAffineTransform(translationX: t.x, y: t.y)
                        CATransaction.begin()
                        CATransaction.setDisableActions(true)
                        for entry in pendingCommitEntries {
                            if let oldPath = entry.layer.path,
                               let shifted = oldPath.mutableCopy(using: &shiftPending) {
                                entry.layer.path = shifted
                            }
                        }
                        CATransaction.commit()
                    }
                    onScrollPan?(CGSize(width: t.x, height: t.y))
                }
            case .ended, .cancelled:
                onScrollPanEnded?()
            default:
                break
            }
        }

        @objc func handlePinch(_ recognizer: UIPinchGestureRecognizer) {
            guard isEnabled else { return }
            switch recognizer.state {
            case .began, .changed:
                let delta = recognizer.scale - 1.0
                recognizer.scale = 1.0
                if abs(delta) > 0.0005 {
                    let anchor = recognizer.location(in: self)
                    onScrollZoom?(delta, anchor)
                }
            default:
                break
            }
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

        func normalizedForce(_ touch: UITouch) -> Double {
            guard touch.maximumPossibleForce > 0 else { return 0.5 }
            return min(1.0, max(0.15, Double(touch.force / touch.maximumPossibleForce)))
        }

        func handleStrokeBegan(touch: UITouch) {
            guard isEnabled else { return }
            let pt = touch.preciseLocation(in: self)
            let force = normalizedForce(touch)
            handleStrokeBeganAt(point: pt, force: force, timestamp: Date().timeIntervalSinceReferenceDate)
        }

        func handleStrokeBeganAt(point pt: CGPoint, force: Double, timestamp: TimeInterval) {
            guard isEnabled else { return }
            updateHoverRing(at: nil)

            if brushStyle.isDirectInkTool {
                isDrawingDirect = true
                hasQuadSegment = false
                lastMidpoint = pt
                rawSamples.removeAll(keepingCapacity: true)
                rawSamples.reserveCapacity(128)
                rawSamples.append(RawInkCaptureSample(screenPoint: pt, force: force, timestamp: timestamp))
                smoothPath = CGMutablePath()
                smoothPath.move(to: pt)
                smoothPath.addLine(to: CGPoint(x: pt.x + 0.15, y: pt.y))
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                liveStrokeLayer.strokeColor = brushStyle.strokeColor
                liveStrokeLayer.lineWidth = brushStyle.lineWidth
                liveStrokeLayer.opacity = brushStyle.opacity
                liveStrokeLayer.path = smoothPath
                predictedStrokeLayer.strokeColor = brushStyle.strokeColor
                predictedStrokeLayer.lineWidth = brushStyle.lineWidth
                predictedStrokeLayer.opacity = brushStyle.opacity
                predictedStrokeLayer.path = nil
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
                var addedAny = false
                for sample in coalesced {
                    let pt = sample.preciseLocation(in: self)
                    if let last = rawSamples.last {
                        let dx = pt.x - last.screenPoint.x
                        let dy = pt.y - last.screenPoint.y
                        if dx * dx + dy * dy < 0.36 { continue }
                    }
                    rawSamples.append(RawInkCaptureSample(screenPoint: pt, force: normalizedForce(sample), timestamp: now))
                    addedAny = true
                    let count = rawSamples.count
                    if count == 2 {
                        let p0 = rawSamples[0].screenPoint
                        let p1 = rawSamples[1].screenPoint
                        let mid = CGPoint(x: (p0.x + p1.x) * 0.5, y: (p0.y + p1.y) * 0.5)
                        smoothPath = CGMutablePath()
                        smoothPath.move(to: p0)
                        smoothPath.addLine(to: mid)
                        hasQuadSegment = true
                        lastMidpoint = mid
                    } else if count >= 3 {
                        let prev = rawSamples[count - 2].screenPoint
                        let curr = rawSamples[count - 1].screenPoint
                        let mid = CGPoint(x: (prev.x + curr.x) * 0.5, y: (prev.y + curr.y) * 0.5)
                        smoothPath.addQuadCurve(to: mid, control: prev)
                        hasQuadSegment = true
                        lastMidpoint = mid
                    }
                }

                let tailPath = CGMutablePath()
                if let lastPt = rawSamples.last?.screenPoint {
                    tailPath.move(to: hasQuadSegment ? lastMidpoint : lastPt)
                    if hasQuadSegment {
                        tailPath.addLine(to: lastPt)
                    }
                    if let predicted = event.predictedTouches(for: touch) {
                        for p in predicted {
                            tailPath.addLine(to: p.preciseLocation(in: self))
                        }
                    }
                }

                CATransaction.begin()
                CATransaction.setDisableActions(true)
                if addedAny {
                    liveStrokeLayer.path = smoothPath
                }
                predictedStrokeLayer.path = tailPath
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
                if let lastPt = finished.last?.screenPoint, hasQuadSegment {
                    smoothPath.addLine(to: lastPt)
                }

                let pending = CAShapeLayer()
                let scale = traitCollection.displayScale > 0 ? traitCollection.displayScale : 2.0
                pending.frame = bounds
                pending.contentsScale = scale
                pending.fillColor = nil
                pending.lineCap = .round
                pending.lineJoin = .round
                pending.strokeColor = brushStyle.strokeColor
                pending.lineWidth = brushStyle.lineWidth
                pending.opacity = brushStyle.opacity
                pending.path = smoothPath

                if pendingCommitEntries.count > 16 {
                    let overflow = pendingCommitEntries.removeFirst()
                    overflow.layer.removeFromSuperlayer()
                }
                let entryRev = lastObservedCommittedRevision
                pendingCommitEntries.append((revisionAtCommit: entryRev, layer: pending))

                CATransaction.begin()
                CATransaction.setDisableActions(true)
                layer.insertSublayer(pending, below: liveStrokeLayer)
                liveStrokeLayer.path = nil
                predictedStrokeLayer.path = nil
                CATransaction.commit()

                // Safety expiry in case layer was locked or commit rejected without incrementing revision.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self, weak pending] in
                    guard let self, let pending else { return }
                    self.pendingCommitEntries.removeAll { $0.layer === pending }
                    CATransaction.begin()
                    CATransaction.setDisableActions(true)
                    pending.removeFromSuperlayer()
                    CATransaction.commit()
                }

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
