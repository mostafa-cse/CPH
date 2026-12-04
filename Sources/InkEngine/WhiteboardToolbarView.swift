import SwiftUI

// MARK: - Shared Pro Studio Tool Orb (Hover-Responsive, Ringed Active State)

public struct ProToolOrb: View {
    public let icon: String
    public let isSelected: Bool
    public let accentColor: Color
    public var idleTint: Color? = nil
    public var size: CGFloat = 28
    public var iconSize: CGFloat = 13
    public let theme: CPHThemeMode
    public let help: String
    public let action: () -> Void

    @State private var isHovered = false

    public init(
        icon: String,
        isSelected: Bool,
        accentColor: Color,
        idleTint: Color? = nil,
        size: CGFloat = 28,
        iconSize: CGFloat = 13,
        theme: CPHThemeMode,
        help: String,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.isSelected = isSelected
        self.accentColor = accentColor
        self.idleTint = idleTint
        self.size = size
        self.iconSize = iconSize
        self.theme = theme
        self.help = help
        self.action = action
    }

    private var palette: CPHPalette { CPHPalette.forTheme(theme) }

    public var body: some View {
        Button {
            withAnimation(.snappy(duration: 0.16)) {
                action()
            }
        } label: {
            Image(systemName: icon)
                .font(.system(size: iconSize, weight: isSelected ? .semibold : .medium))
                .frame(width: size, height: size)
                .background(
                    Circle()
                        .fill(
                            isSelected
                                ? accentColor
                                : (isHovered ? (theme.isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06)) : Color.clear)
                        )
                )
                .overlay(
                    Circle()
                        .stroke(
                            isSelected
                                ? Color.white.opacity(theme.isDark ? 0.18 : 0.25)
                                : (isHovered ? palette.border.opacity(0.75) : Color.clear),
                            lineWidth: 0.75
                        )
                )
                .foregroundStyle(
                    isSelected
                        ? palette.accentInk
                        : (isHovered ? palette.textPrimary : (idleTint ?? palette.textSecondary))
                )
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering }
        }
        .help(help)
    }
}

public struct ProStudioCapsuleModifier: ViewModifier {
    public let theme: CPHThemeMode
    public var elevated: Bool = true

    private var palette: CPHPalette { CPHPalette.forTheme(theme) }

    public func body(content: Content) -> some View {
        content
            .background(
                Capsule()
                    .fill(theme.isDark ? Color(hex: "#181B20").opacity(elevated ? 0.94 : 0.90) : palette.surface.opacity(0.97))
            )
            .overlay(
                Capsule()
                    .stroke(
                        theme.isDark ? Color.white.opacity(elevated ? 0.13 : 0.10) : palette.border.opacity(0.95),
                        lineWidth: 0.8
                    )
            )
            .shadow(
                color: Color.black.opacity(elevated ? (theme.isDark ? 0.44 : 0.12) : (theme.isDark ? 0.18 : 0.05)),
                radius: elevated ? 16 : 5,
                y: elevated ? 6 : 2
            )
    }
}

// MARK: - Responsive Contextual Floating Whiteboard Toolbar (Matrix, Points, Geometry, Chess)

public struct WhiteboardToolbarView: View {
    @Bindable public var ink: InkController
    public let scope: String
    public let theme: CPHThemeMode
    public var allowTape: Bool = true
    public var allowLasso: Bool = true

    public init(
        ink: InkController,
        scope: String,
        theme: CPHThemeMode,
        allowTape: Bool = true,
        allowLasso: Bool = true
    ) {
        self.ink = ink
        self.scope = scope
        self.theme = theme
        self.allowTape = allowTape
        self.allowLasso = allowLasso
    }

    private var palette: CPHPalette { CPHPalette.forTheme(theme) }

    public var body: some View {
        if ink.activeTool != .none {
            let rowContent = HStack(spacing: 6) {
                if ink.activeTool == .laser {
                    laserControls
                } else if ink.activeTool == .eraser {
                    eraserControls
                } else if ink.activeTool == .lasso {
                    lassoControls
                } else if ink.activeTool == .tape {
                    tapeControls
                } else {
                    colorSwatches
                    hairlineDivider
                    sizeDots
                    hairlineDivider
                    shapeSnapButton
                }

                #if os(iOS)
                hairlineDivider
                ProToolOrb(
                    icon: "applepencil",
                    isSelected: ink.pencilOnlyDraws,
                    accentColor: palette.accent,
                    size: 26,
                    iconSize: 12,
                    theme: theme,
                    help: ink.pencilOnlyDraws ? "Apple Pencil Only (Finger Pans) — Tap to Draw with Finger" : "Draw with Finger Enabled — Tap for Apple Pencil Only"
                ) {
                    ink.pencilOnlyDraws.toggle()
                }
                #endif

                hairlineDivider

                // Clear Ink
                let hasInk = !ink.strokes(for: scope).isEmpty || !ink.tapes(for: scope).isEmpty
                Button {
                    ink.clearScope(scope)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .medium))
                        .frame(width: 26, height: 26)
                        .foregroundStyle(hasInk ? Color(hex: "#F43F5E") : palette.textMuted.opacity(0.4))
                }
                .buttonStyle(.plain)
                .disabled(!hasInk)
                .help("Clear Ink & Tape")

                // Done Pill
                Button {
                    withAnimation(.snappy(duration: 0.18)) {
                        ink.activeTool = .none
                        ink.clearSelection()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                        Text("Done")
                            .font(.system(size: 11.5, weight: .semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule().fill(theme.isDark ? Color(hex: "#F1F5F9") : palette.accent)
                    )
                    .foregroundStyle(theme.isDark ? Color(hex: "#0F172A") : Color.white)
                }
                .buttonStyle(.plain)
                .help("Exit Drawing Mode (Esc)")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)

            ViewThatFits(in: .horizontal) {
                rowContent
                    .fixedSize(horizontal: true, vertical: false)
                    .modifier(ProStudioCapsuleModifier(theme: theme, elevated: true))
                ScrollView(.horizontal, showsIndicators: false) {
                    rowContent
                }
                .modifier(ProStudioCapsuleModifier(theme: theme, elevated: true))
            }
        }
    }

    private var hairlineDivider: some View {
        Rectangle()
            .fill(theme.isDark ? Color.white.opacity(0.12) : palette.border.opacity(0.7))
            .frame(width: 1, height: 16)
            .padding(.horizontal, 2)
    }

    private var shapeSnapButton: some View {
        Button {
            ink.shapeRecognitionEnabled.toggle()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "square.on.circle")
                    .font(.system(size: 11, weight: .semibold))
                Text("Snap")
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule().fill(
                    ink.shapeRecognitionEnabled
                        ? palette.accent.opacity(theme.isDark ? 0.24 : 0.14)
                        : Color.clear
                )
            )
            .overlay(
                Capsule().stroke(
                    ink.shapeRecognitionEnabled ? palette.accent.opacity(0.8) : palette.border.opacity(0.5),
                    lineWidth: 1
                )
            )
            .foregroundStyle(ink.shapeRecognitionEnabled ? (theme.isDark ? Color.white : palette.accent) : palette.textSecondary)
        }
        .buttonStyle(.plain)
        .help("Auto-snap lines, circles & rectangles")
    }

    private var colorSwatches: some View {
        HStack(spacing: 6) {
            ForEach(InkColorPreset.allCases) { preset in
                let selected = ink.inkColor == preset
                let swatch = preset.color(for: theme)
                Button {
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.78)) {
                        ink.inkColor = preset
                    }
                } label: {
                    Circle()
                        .fill(swatch)
                        .frame(width: 15, height: 15)
                        .padding(2.5)
                        .overlay(
                            Circle()
                                .stroke(
                                    selected ? (theme.isDark ? Color.white : palette.accent) : palette.border.opacity(0.45),
                                    lineWidth: selected ? 1.8 : 0.8
                                )
                        )
                        .shadow(color: selected ? swatch.opacity(0.5) : .clear, radius: 4)
                        .scaleEffect(selected ? 1.08 : 1.0)
                }
                .buttonStyle(.plain)
                .help(preset.label)
            }
        }
    }

    private var sizeDots: some View {
        HStack(spacing: 3) {
            ForEach(InkSizePreset.allCases) { size in
                let selected = ink.inkSize == size
                let dot: CGFloat = size == .fine ? 4.5 : (size == .medium ? 7.5 : 10.5)
                Button {
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.8)) {
                        ink.inkSize = size
                    }
                } label: {
                    Circle()
                        .fill(selected ? (theme.isDark ? Color.white : palette.accent) : palette.textSecondary.opacity(0.75))
                        .frame(width: dot, height: dot)
                        .frame(width: 24, height: 24)
                        .background(
                            Circle().fill(selected ? palette.accent.opacity(theme.isDark ? 0.24 : 0.14) : Color.clear)
                        )
                        .overlay(
                            Circle().stroke(selected ? palette.accent.opacity(0.85) : Color.clear, lineWidth: 1.2)
                        )
                }
                .buttonStyle(.plain)
                .help("\(size.label) Stroke")
            }
        }
    }

    private var eraserControls: some View {
        HStack(spacing: 4) {
            ForEach([InkEraserMode.stroke, InkEraserMode.partial], id: \.self) { mode in
                let active = ink.eraserMode == mode
                Button {
                    ink.eraserMode = mode
                } label: {
                    Text(mode == .stroke ? "Whole Stroke" : "Precision")
                        .font(.system(size: 11, weight: active ? .semibold : .medium))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            Capsule().fill(active ? palette.accent.opacity(theme.isDark ? 0.24 : 0.14) : Color.clear)
                        )
                        .overlay(
                            Capsule().stroke(active ? palette.accent.opacity(0.85) : Color.clear, lineWidth: 1)
                        )
                        .foregroundStyle(active ? (theme.isDark ? Color.white : palette.accent) : palette.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var lassoControls: some View {
        HStack(spacing: 7) {
            Text("\(ink.selectedStrokeIDs.count) selected")
                .font(CPHFont.mono(11, weight: .semibold))
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            if !ink.selectedStrokeIDs.isEmpty {
                ForEach(InkColorPreset.allCases) { preset in
                    Button {
                        ink.recolorSelectedStrokes(preset, scope: scope)
                    } label: {
                        Circle()
                            .fill(preset.color(for: theme))
                            .frame(width: 14, height: 14)
                            .overlay(Circle().stroke(palette.border.opacity(0.6), lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                    .help("Recolor to \(preset.label)")
                }

                ProToolOrb(
                    icon: "plus.square.on.square",
                    isSelected: false,
                    accentColor: palette.accent,
                    size: 24,
                    iconSize: 11.5,
                    theme: theme,
                    help: "Duplicate Selection"
                ) {
                    ink.duplicateSelectedStrokes(scope: scope)
                }

                ProToolOrb(
                    icon: "delete.left",
                    isSelected: false,
                    accentColor: Color(hex: "#F43F5E"),
                    idleTint: Color(hex: "#F43F5E"),
                    size: 24,
                    iconSize: 11.5,
                    theme: theme,
                    help: "Delete Selected Strokes"
                ) {
                    ink.deleteSelectedStrokes(scope: scope)
                }

                Button("Clear") { ink.clearSelection() }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(palette.textMuted)
            } else {
                Text("Loop strokes to move, recolor or delete")
                    .font(.system(size: 11))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(palette.textMuted)
            }
        }
    }

    private var tapeControls: some View {
        HStack(spacing: 6) {
            ForEach(["#F59E0B", "#38BDF8", "#10B981", "#F43F5E"], id: \.self) { hex in
                let selected = ink.tapeColorHex.uppercased() == hex.uppercased()
                Button {
                    ink.tapeColorHex = hex
                } label: {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color(hex: hex))
                        .frame(width: 18, height: 13)
                        .padding(2)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .stroke(selected ? (theme.isDark ? Color.white : palette.accent) : Color.clear, lineWidth: 1.5)
                        )
                }
                .buttonStyle(.plain)
            }
            if !ink.tapes(for: scope).isEmpty {
                hairlineDivider
                Button("Reveal All") { ink.setAllTapesRevealed(true, scope: scope) }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(palette.accent)
                Button("Cover All") { ink.setAllTapesRevealed(false, scope: scope) }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(palette.textSecondary)
            } else {
                Text("Drag to cover · Tap to reveal")
                    .font(.system(size: 11))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(palette.textMuted)
            }
        }
    }

    private var laserControls: some View {
        HStack(spacing: 7) {
            ForEach(LaserColorPreset.allCases) { preset in
                let selected = ink.laserColor == preset
                Button {
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.78)) {
                        ink.laserColor = preset
                    }
                } label: {
                    Circle()
                        .fill(preset.swatchColor)
                        .frame(width: 15, height: 15)
                        .padding(2.5)
                        .shadow(color: preset.haloColor.opacity(selected ? 0.9 : 0.3), radius: selected ? 6 : 2)
                        .overlay(
                            Circle()
                                .stroke(selected ? (theme.isDark ? Color.white : palette.accent) : Color.clear, lineWidth: 1.8)
                        )
                }
                .buttonStyle(.plain)
                .help(preset.label)
            }
            Text("Fades smoothly after release")
                .font(.system(size: 11))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(palette.textSecondary)
        }
    }
}
