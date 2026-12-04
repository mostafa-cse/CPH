#if os(macOS)
import AppKit
import QuartzCore
import SwiftUI

/// Immutable brush descriptor pushed to the native AppKit CALayer for 0-frame-delay handwriting.
public struct MacLiveBrushStyle: Equatable {
    public var isDirectInkTool: Bool
    public var isEraser: Bool
    public var isLaser: Bool
    public var strokeColor: CGColor
    public var lineWidth: CGFloat
    public var opacity: Float
    public var hoverRadius: CGFloat
    public var hoverRingColor: CGColor

    public init(
        isDirectInkTool: Bool,
        isEraser: Bool,
        isLaser: Bool,
        strokeColor: CGColor,
        lineWidth: CGFloat,
        opacity: Float,
        hoverRadius: CGFloat,
        hoverRingColor: CGColor
    ) {
        self.isDirectInkTool = isDirectInkTool
        self.isEraser = isEraser
        self.isLaser = isLaser
        self.strokeColor = strokeColor
        self.lineWidth = lineWidth
        self.opacity = opacity
        self.hoverRadius = hoverRadius
        self.hoverRingColor = hoverRingColor
    }
}

public struct RawCaptureSample {
    public let screenPoint: CGPoint
    public let force: Double
    public let timestamp: TimeInterval

    public init(screenPoint: CGPoint, force: Double, timestamp: TimeInterval) {
        self.screenPoint = screenPoint
        self.force = force
        self.timestamp = timestamp
    }
}

/// Zero-latency macOS AppKit ink capture surface with direct hardware-composited CAShapeLayer
/// live stroke rendering and native hover cursor ring (zero SwiftUI view re-evaluations while writing!).
public struct MacInkInputCaptureView: NSViewRepresentable {
    public var isEnabled: Bool
    public var brushStyle: MacLiveBrushStyle
    public var onDirectStrokeCommitted: ([RawCaptureSample]) -> Void
    public var onPointerBegan: (CGPoint, Double) -> Void
    public var onPointerMoved: (CGPoint, Double) -> Void
    public var onPointerEnded: () -> Void
    public var onScrollPan: ((CGSize) -> Void)?
    public var onScrollZoom: ((CGFloat, CGPoint) -> Void)?

    public init(
        isEnabled: Bool,
        brushStyle: MacLiveBrushStyle,
        onDirectStrokeCommitted: @escaping ([RawCaptureSample]) -> Void,
        onPointerBegan: @escaping (CGPoint, Double) -> Void,
        onPointerMoved: @escaping (CGPoint, Double) -> Void,
        onPointerEnded: @escaping () -> Void,
        onScrollPan: ((CGSize) -> Void)? = nil,
        onScrollZoom: ((CGFloat, CGPoint) -> Void)? = nil
    ) {
        self.isEnabled = isEnabled
        self.brushStyle = brushStyle
        self.onDirectStrokeCommitted = onDirectStrokeCommitted
        self.onPointerBegan = onPointerBegan
        self.onPointerMoved = onPointerMoved
        self.onPointerEnded = onPointerEnded
        self.onScrollPan = onScrollPan
        self.onScrollZoom = onScrollZoom
    }

    public func makeNSView(context: Context) -> CaptureNSView {
        let view = CaptureNSView()
        view.wantsLayer = true
        view.setupLayers()
        return view
    }

    public func updateNSView(_ nsView: CaptureNSView, context: Context) {
        nsView.isEnabled = isEnabled
        nsView.applyBrushStyle(brushStyle)
        nsView.onDirectStrokeCommitted = onDirectStrokeCommitted
        nsView.onPointerBegan = onPointerBegan
        nsView.onPointerMoved = onPointerMoved
        nsView.onPointerEnded = onPointerEnded
        nsView.onScrollPan = onScrollPan
        nsView.onScrollZoom = onScrollZoom
        if !isEnabled {
            nsView.hideHoverAndClearLiveStroke()
        }
    }

    public final class CaptureNSView: NSView {
        var isEnabled: Bool = false
        var brushStyle: MacLiveBrushStyle = MacLiveBrushStyle(
            isDirectInkTool: false,
            isEraser: false,
            isLaser: false,
            strokeColor: NSColor.white.cgColor,
            lineWidth: 4,
            opacity: 1,
            hoverRadius: 4,
            hoverRingColor: NSColor.white.cgColor
        )
        var onDirectStrokeCommitted: (([RawCaptureSample]) -> Void)?
        var onPointerBegan: ((CGPoint, Double) -> Void)?
        var onPointerMoved: ((CGPoint, Double) -> Void)?
        var onPointerEnded: (() -> Void)?
        var onScrollPan: ((CGSize) -> Void)?
        var onScrollZoom: ((CGFloat, CGPoint) -> Void)?

        private var trackingArea: NSTrackingArea?
        private let liveStrokeLayer = CAShapeLayer()
        private let hoverRingLayer = CAShapeLayer()

        // Local zero-allocation-churn direct stroke buffer (never touches SwiftUI @State during drag!)
        private var isDrawingDirectStroke = false
        private var rawSamples: [RawCaptureSample] = []
        private var committedSmoothPath = CGMutablePath()

        override public var isFlipped: Bool { true }

        func setupLayers() {
            guard let root = layer else { return }
            root.masksToBounds = true

            liveStrokeLayer.fillColor = nil
            liveStrokeLayer.lineCap = .round
            liveStrokeLayer.lineJoin = .round
            liveStrokeLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2.0
            root.addSublayer(liveStrokeLayer)

            hoverRingLayer.fillColor = nil
            hoverRingLayer.lineWidth = 1.4
            hoverRingLayer.isHidden = true
            hoverRingLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2.0
            root.addSublayer(hoverRingLayer)
        }

        override public func layout() {
            super.layout()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            liveStrokeLayer.frame = bounds
            hoverRingLayer.frame = bounds
            CATransaction.commit()
        }

        func applyBrushStyle(_ style: MacLiveBrushStyle) {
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
            isDrawingDirectStroke = false
            rawSamples.removeAll(keepingCapacity: true)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            liveStrokeLayer.path = nil
            hoverRingLayer.isHidden = true
            CATransaction.commit()
        }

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

        private func updateHoverRing(at pt: CGPoint?) {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            guard isEnabled, let pt else {
                hoverRingLayer.isHidden = true
                CATransaction.commit()
                return
            }
            let r = max(2.5, brushStyle.hoverRadius)
            hoverRingLayer.isHidden = false
            hoverRingLayer.path = CGPath(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2), transform: nil)
            CATransaction.commit()
        }

        override public func mouseMoved(with event: NSEvent) {
            updateHoverRing(at: isEnabled ? localPoint(event) : nil)
        }

        override public func mouseExited(with event: NSEvent) {
            updateHoverRing(at: nil)
        }

        override public func mouseDown(with event: NSEvent) {
            guard isEnabled else { return }
            let pt = localPoint(event)
            let force = pressureValue(event)
            updateHoverRing(at: pt)

            if brushStyle.isDirectInkTool {
                isDrawingDirectStroke = true
                rawSamples.removeAll(keepingCapacity: true)
                rawSamples.reserveCapacity(128)
                let now = Date().timeIntervalSinceReferenceDate
                rawSamples.append(RawCaptureSample(screenPoint: pt, force: force, timestamp: now))

                committedSmoothPath = CGMutablePath()
                committedSmoothPath.move(to: pt)
                committedSmoothPath.addLine(to: CGPoint(x: pt.x + 0.15, y: pt.y))

                CATransaction.begin()
                CATransaction.setDisableActions(true)
                liveStrokeLayer.path = committedSmoothPath
                CATransaction.commit()
            } else {
                onPointerBegan?(pt, force)
            }
        }

        override public func mouseDragged(with event: NSEvent) {
            guard isEnabled else { return }
            let pt = localPoint(event)
            let force = pressureValue(event)
            updateHoverRing(at: pt)

            if isDrawingDirectStroke {
                if let last = rawSamples.last {
                    let dx = pt.x - last.screenPoint.x
                    let dy = pt.y - last.screenPoint.y
                    if dx * dx + dy * dy < 0.36 { return }
                }
                let now = Date().timeIntervalSinceReferenceDate
                rawSamples.append(RawCaptureSample(screenPoint: pt, force: force, timestamp: now))

                let count = rawSamples.count
                if count == 2 {
                    let p0 = rawSamples[0].screenPoint
                    let p1 = rawSamples[1].screenPoint
                    let mid = CGPoint(x: (p0.x + p1.x) * 0.5, y: (p0.y + p1.y) * 0.5)
                    committedSmoothPath = CGMutablePath()
                    committedSmoothPath.move(to: p0)
                    committedSmoothPath.addLine(to: mid)
                } else if count >= 3 {
                    let prev = rawSamples[count - 2].screenPoint
                    let curr = rawSamples[count - 1].screenPoint
                    let mid = CGPoint(x: (prev.x + curr.x) * 0.5, y: (prev.y + curr.y) * 0.5)
                    committedSmoothPath.addQuadCurve(to: mid, control: prev)
                }

                // Append zero-lag live tip segment straight to the exact current pen position!
                let displayPath = committedSmoothPath.mutableCopy() ?? committedSmoothPath
                displayPath.addLine(to: pt)

                CATransaction.begin()
                CATransaction.setDisableActions(true)
                liveStrokeLayer.path = displayPath
                CATransaction.commit()
            } else {
                onPointerMoved?(pt, force)
            }
        }

        override public func mouseUp(with event: NSEvent) {
            guard isEnabled else { return }
            if isDrawingDirectStroke {
                isDrawingDirectStroke = false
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

        override public func scrollWheel(with event: NSEvent) {
            if event.modifierFlags.contains(.command) || event.modifierFlags.contains(.option), let onScrollZoom {
                onScrollZoom(event.scrollingDeltaY * 0.012, localPoint(event))
            } else if let onScrollPan {
                let scale: CGFloat = event.hasPreciseScrollingDeltas ? 1.0 : 12.0
                onScrollPan(CGSize(width: event.scrollingDeltaX * scale, height: event.scrollingDeltaY * scale))
            } else {
                super.scrollWheel(with: event)
            }
        }

        override public func magnify(with event: NSEvent) {
            if let onScrollZoom {
                onScrollZoom(event.magnification, localPoint(event))
            } else {
                super.magnify(with: event)
            }
        }
    }
}

/// Passive macOS scroll & pinch recognizer for canvas views when pointer mode is active (no drawing tool selected).
/// Uses a local NSEvent monitor scoped to this view's frame so child SwiftUI controls remain 100% interactive.
public struct MacCanvasScrollMonitorView: NSViewRepresentable {
    public var onScrollPan: (CGSize) -> Void
    public var onScrollZoom: (CGFloat, CGPoint) -> Void
    public var onModifierClick: ((CGPoint) -> Bool)?

    public init(
        onScrollPan: @escaping (CGSize) -> Void,
        onScrollZoom: @escaping (CGFloat, CGPoint) -> Void,
        onModifierClick: ((CGPoint) -> Bool)? = nil
    ) {
        self.onScrollPan = onScrollPan
        self.onScrollZoom = onScrollZoom
        self.onModifierClick = onModifierClick
    }

    public func makeNSView(context: Context) -> MonitorNSView {
        let view = MonitorNSView()
        view.onScrollPan = onScrollPan
        view.onScrollZoom = onScrollZoom
        view.onModifierClick = onModifierClick
        return view
    }

    public func updateNSView(_ nsView: MonitorNSView, context: Context) {
        nsView.onScrollPan = onScrollPan
        nsView.onScrollZoom = onScrollZoom
        nsView.onModifierClick = onModifierClick
    }

    public final class MonitorNSView: NSView {
        var onScrollPan: ((CGSize) -> Void)?
        var onScrollZoom: ((CGFloat, CGPoint) -> Void)?
        var onModifierClick: ((CGPoint) -> Bool)?
        private var scrollMonitor: Any?
        private var magnifyMonitor: Any?
        private var clickMonitor: Any?

        override public var isFlipped: Bool { true }
        override public func hitTest(_ point: NSPoint) -> NSView? { nil }

        override public func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            removeMonitors()
            guard window != nil else { return }
            scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self, let win = self.window, event.window === win else { return event }
                let pt = self.convert(event.locationInWindow, from: nil)
                guard self.bounds.contains(pt) else { return event }
                // Let embedded TextEditors (NSTextView) and nested NSScrollViews (floating popovers/cards) scroll normally.
                if let hit = win.contentView?.hitTest(event.locationInWindow) {
                    if hit is NSTextView || hit.enclosingScrollView != nil {
                        return event
                    }
                }
                if event.modifierFlags.contains(.command) || event.modifierFlags.contains(.option) {
                    self.onScrollZoom?(event.scrollingDeltaY * 0.012, pt)
                    return nil
                } else {
                    let scale: CGFloat = event.hasPreciseScrollingDeltas ? 1.0 : 12.0
                    self.onScrollPan?(CGSize(width: event.scrollingDeltaX * scale, height: event.scrollingDeltaY * scale))
                    return nil
                }
            }
            magnifyMonitor = NSEvent.addLocalMonitorForEvents(matching: .magnify) { [weak self] event in
                guard let self, let win = self.window, event.window === win else { return event }
                let pt = self.convert(event.locationInWindow, from: nil)
                guard self.bounds.contains(pt) else { return event }
                self.onScrollZoom?(event.magnification, pt)
                return nil
            }
            clickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
                guard let self, let onModifierClick = self.onModifierClick, let win = self.window, event.window === win else { return event }
                let mods = event.modifierFlags.intersection([.control, .command, .shift])
                if event.type == .rightMouseDown && !mods.contains(.control) {
                    return event
                }
                guard !mods.isEmpty else { return event }
                let pt = self.convert(event.locationInWindow, from: nil)
                guard self.bounds.contains(pt) else { return event }
                if let hit = win.contentView?.hitTest(event.locationInWindow) {
                    if hit is NSTextView || hit is NSTextField || hit is NSControl {
                        return event
                    }
                }
                return onModifierClick(pt) ? nil : event
            }
        }

        private func removeMonitors() {
            if let scrollMonitor { NSEvent.removeMonitor(scrollMonitor); self.scrollMonitor = nil }
            if let magnifyMonitor { NSEvent.removeMonitor(magnifyMonitor); self.magnifyMonitor = nil }
            if let clickMonitor { NSEvent.removeMonitor(clickMonitor); self.clickMonitor = nil }
        }

        deinit {
            removeMonitors()
        }
    }
}
#endif
