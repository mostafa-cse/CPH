#if os(macOS)
import AppKit
import SwiftUI

/// Lightweight macOS AppKit capture surface supporting mouse, trackpad, and stylus tablet pressure
/// for world-space Pen, Pencil, Highlighter, Eraser, Lasso, Tape, and Laser tools.
public struct MacInkInputCaptureView: NSViewRepresentable {
    public var isEnabled: Bool
    public var onHoverChanged: (CGPoint?) -> Void
    public var onPointerBegan: (CGPoint, Double) -> Void
    public var onPointerMoved: (CGPoint, Double) -> Void
    public var onPointerEnded: () -> Void
    public var onScrollZoom: ((CGFloat, CGPoint) -> Void)?

    public init(
        isEnabled: Bool,
        onHoverChanged: @escaping (CGPoint?) -> Void,
        onPointerBegan: @escaping (CGPoint, Double) -> Void,
        onPointerMoved: @escaping (CGPoint, Double) -> Void,
        onPointerEnded: @escaping () -> Void,
        onScrollZoom: ((CGFloat, CGPoint) -> Void)? = nil
    ) {
        self.isEnabled = isEnabled
        self.onHoverChanged = onHoverChanged
        self.onPointerBegan = onPointerBegan
        self.onPointerMoved = onPointerMoved
        self.onPointerEnded = onPointerEnded
        self.onScrollZoom = onScrollZoom
    }

    public func makeNSView(context: Context) -> CaptureNSView {
        let view = CaptureNSView()
        view.wantsLayer = true
        return view
    }

    public func updateNSView(_ nsView: CaptureNSView, context: Context) {
        nsView.isEnabled = isEnabled
        nsView.onHoverChanged = onHoverChanged
        nsView.onPointerBegan = onPointerBegan
        nsView.onPointerMoved = onPointerMoved
        nsView.onPointerEnded = onPointerEnded
        nsView.onScrollZoom = onScrollZoom
    }

    public final class CaptureNSView: NSView {
        var isEnabled: Bool = false
        var onHoverChanged: ((CGPoint?) -> Void)?
        var onPointerBegan: ((CGPoint, Double) -> Void)?
        var onPointerMoved: ((CGPoint, Double) -> Void)?
        var onPointerEnded: (() -> Void)?
        var onScrollZoom: ((CGFloat, CGPoint) -> Void)?
        private var trackingArea: NSTrackingArea?

        override public var isFlipped: Bool { true }

        override public func hitTest(_ point: NSPoint) -> NSView? {
            isEnabled ? super.hitTest(point) : nil
        }

        override public func updateTrackingAreas() {
            super.updateTrackingAreas()
            if let trackingArea { removeTrackingArea(trackingArea) }
            let area = NSTrackingArea(
                rect: bounds,
                options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
                owner: self,
                userInfo: nil
            )
            addTrackingArea(area)
            trackingArea = area
        }

        private func localPoint(_ event: NSEvent) -> CGPoint {
            convert(event.locationInWindow, from: nil)
        }

        private func pressureValue(_ event: NSEvent) -> Double {
            event.pressure > 0 ? min(1.0, max(0.15, Double(event.pressure))) : 0.5
        }

        override public func mouseMoved(with event: NSEvent) {
            onHoverChanged?(isEnabled ? localPoint(event) : nil)
        }

        override public func mouseExited(with event: NSEvent) {
            onHoverChanged?(nil)
        }

        override public func mouseDown(with event: NSEvent) {
            guard isEnabled else { return }
            onPointerBegan?(localPoint(event), pressureValue(event))
        }

        override public func mouseDragged(with event: NSEvent) {
            guard isEnabled else { return }
            onPointerMoved?(localPoint(event), pressureValue(event))
        }

        override public func mouseUp(with event: NSEvent) {
            guard isEnabled else { return }
            onPointerEnded?()
        }

        override public func scrollWheel(with event: NSEvent) {
            if let onScrollZoom, event.modifierFlags.contains(.command) || abs(event.scrollingDeltaY) > 0 {
                onScrollZoom(event.scrollingDeltaY, localPoint(event))
            } else {
                super.scrollWheel(with: event)
            }
        }
    }
}
#endif
