import SwiftUI

/// Responsive contextual floating toolbar for Pen, Pencil, Highlighter, Eraser, Lasso, Tape, and Laser.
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
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    instrumentCluster
                    Divider().frame(height: 18)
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
                        Divider().frame(height: 18)
                        sizePresets
                        Divider().frame(height: 18)
                        Toggle(isOn: $ink.shapeRecognitionEnabled) {
                            Label("Snap", systemImage: "square.on.circle")
                                .font(.caption2.weight(.semibold))
                        }
                        .toggleStyle(.button)
                        .controlSize(.small)
                    }

                    #if os(iOS)
                    Divider().frame(height: 18)
                    Toggle(isOn: $ink.pencilOnlyDraws) {
                        Image(systemName: "applepencil")
                            .font(.caption.weight(.semibold))
                    }
                    .toggleStyle(.button)
                    .controlSize(.small)
                    .help("Pencil-only drawing (finger pans)")
                    #endif

                    Divider().frame(height: 18)

                    Button {
                        ink.undo(scope: scope)
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .buttonStyle(.borderless)
                    .help("Undo Ink")

                    Button {
                        ink.redo(scope: scope)
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                    }
                    .buttonStyle(.borderless)
                    .help("Redo Ink")

                    Button(role: .destructive) {
                        ink.clearScope(scope)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                    .disabled(ink.strokes(for: scope).isEmpty && ink.tapes(for: scope).isEmpty)
                    .help("Clear Ink & Tape")

                    Button {
                        ink.activeTool = .none
                    } label: {
                        Label("Done", systemImage: "checkmark")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
            }
            .frame(maxWidth: 760)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(palette.border, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.28), radius: 14, y: 6)
        }
    }

    private var instrumentCluster: some View {
        HStack(spacing: 4) {
            ForEach(visibleInstruments, id: \.self) { tool in
                Button {
                    ink.selectTool(tool)
                } label: {
                    Image(systemName: tool.systemImage)
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 28, height: 26)
                }
                .buttonStyle(.plain)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(ink.activeTool == tool ? palette.accent : Color.clear)
                )
                .foregroundStyle(ink.activeTool == tool ? Color.white : palette.textSecondary)
                .help(tool.label)
            }
        }
    }

    private var visibleInstruments: [InkToolKind] {
        var list: [InkToolKind] = [.fountainPen, .ballpointPen, .pencil, .highlighter, .eraser]
        if allowLasso { list.append(.lasso) }
        if allowTape { list.append(.tape) }
        list.append(.laser)
        return list
    }

    private var colorSwatches: some View {
        HStack(spacing: 6) {
            ForEach(InkColorPreset.allCases) { preset in
                let selected = ink.inkColor == preset
                Button {
                    ink.inkColor = preset
                } label: {
                    Circle()
                        .fill(preset.color(for: theme))
                        .frame(width: 17, height: 17)
                        .overlay(
                            Circle()
                                .stroke(selected ? Color.white : palette.border, lineWidth: selected ? 2.2 : 1)
                        )
                        .scaleEffect(selected ? 1.12 : 1.0)
                }
                .buttonStyle(.plain)
                .help(preset.label)
            }
        }
    }

    private var sizePresets: some View {
        HStack(spacing: 4) {
            ForEach(InkSizePreset.allCases) { size in
                let selected = ink.inkSize == size
                Button {
                    ink.inkSize = size
                } label: {
                    Text(size.label)
                        .font(CPHFont.mono(11, weight: .bold))
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(selected ? palette.surfaceElevated : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(selected ? palette.accent : Color.clear, lineWidth: 1)
                )
                .foregroundStyle(selected ? palette.textPrimary : palette.textMuted)
            }
        }
    }

    private var eraserControls: some View {
        Picker("Eraser Mode", selection: $ink.eraserMode) {
            Text("Stroke").tag(InkEraserMode.stroke)
            Text("Partial").tag(InkEraserMode.partial)
        }
        .pickerStyle(.segmented)
        .frame(width: 140)
    }

    private var lassoControls: some View {
        HStack(spacing: 8) {
            Text("\(ink.selectedStrokeIDs.count) selected")
                .font(CPHFont.mono(11, weight: .medium))
                .foregroundStyle(palette.textSecondary)

            if !ink.selectedStrokeIDs.isEmpty {
                ForEach(InkColorPreset.allCases) { preset in
                    Button {
                        ink.recolorSelectedStrokes(preset, scope: scope)
                    } label: {
                        Circle()
                            .fill(preset.color(for: theme))
                            .frame(width: 15, height: 15)
                            .overlay(Circle().stroke(palette.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .help("Recolor to \(preset.label)")
                }

                Button {
                    ink.duplicateSelectedStrokes(scope: scope)
                } label: {
                    Image(systemName: "plus.square.on.square")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Duplicate Selection")

                Button(role: .destructive) {
                    ink.deleteSelectedStrokes(scope: scope)
                } label: {
                    Label("Delete", systemImage: "delete.left")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button("Deselect") {
                    ink.clearSelection()
                }
                .buttonStyle(.borderless)
                .font(.caption)
            } else {
                Text("Loop strokes to move, recolor, duplicate or delete")
                    .font(.caption)
                    .foregroundStyle(palette.textMuted)
            }
        }
    }

    private var tapeControls: some View {
        HStack(spacing: 6) {
            Text("Drag to place Tape · Tap to Reveal")
                .font(.caption)
                .foregroundStyle(palette.textSecondary)
            ForEach(["#F59E0B", "#38BDF8", "#10B981", "#F43F5E"], id: \.self) { hex in
                Button {
                    ink.tapeColorHex = hex
                } label: {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: hex))
                        .frame(width: 18, height: 14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(ink.tapeColorHex == hex ? Color.white : Color.clear, lineWidth: 1.5)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var laserControls: some View {
        HStack(spacing: 8) {
            ForEach(LaserColorPreset.allCases) { preset in
                let selected = ink.laserColor == preset
                Button {
                    ink.laserColor = preset
                } label: {
                    Circle()
                        .fill(preset.swatchColor)
                        .frame(width: 18, height: 18)
                        .shadow(color: preset.haloColor, radius: selected ? 6 : 2)
                        .overlay(
                            Circle()
                                .stroke(selected ? Color.white : Color.clear, lineWidth: 2)
                        )
                }
                .buttonStyle(.plain)
                .help(preset.label)
            }
            Text("Draw anywhere · fades after release")
                .font(.caption)
                .foregroundStyle(palette.textSecondary)
        }
    }
}
