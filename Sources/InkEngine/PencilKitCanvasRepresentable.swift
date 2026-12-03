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
    public var onHoverChanged: (CGPoint?) -> Void
    public var onPointerBegan: (CGPoint, Double) -> Void
    public var onPointerMoved: (CGPoint, Double) -> Void
    public var onPointerEnded: () -> Void
    public var onDoubleTapPencil: () -> Void

    public init(
        isEnabled: Bool,
        pencilOnlyDraws: Bool,
        onHoverChanged: @escaping (CGPoint?) -> Void,
        onPointerBegan: @escaping (CGPoint, Double) -> Void,
        onPointerMoved: @escaping (CGPoint, Double) -> Void,
        onPointerEnded: @escaping () -> Void,
        onDoubleTapPencil: @escaping () -> Void
    ) {
        self.isEnabled = isEnabled
        self.pencilOnlyDraws = pencilOnlyDraws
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
        var onHoverChanged: ((CGPoint?) -> Void)?
        var onPointerBegan: ((CGPoint, Double) -> Void)?
        var onPointerMoved: ((CGPoint, Double) -> Void)?
        var onPointerEnded: (() -> Void)?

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
            onPointerBegan?(touch.location(in: self), normalizedForce(touch))
        }

        override public func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard isEnabled, let touch = touches.first else { return }
            if pencilOnlyDraws && touch.type != .pencil { return }
            if let coalesced = event?.coalescedTouches(for: touch), !coalesced.isEmpty {
                for sample in coalesced {
                    onPointerMoved?(sample.location(in: self), normalizedForce(sample))
                }
            } else {
                onPointerMoved?(touch.location(in: self), normalizedForce(touch))
            }
        }

        override public func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            onPointerEnded?()
        }

        override public func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            onPointerEnded?()
        }
    }
}
#endif
