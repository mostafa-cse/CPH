import SwiftUI

/// Noteful-style per-page Layers inspector: visibility, lock, reorder, opacity, rename, and delete.
public struct LayersInspectorPopover: View {
    @Bindable public var store: NotebookStore
    @Bindable public var ink: InkController
    public let theme: CPHThemeMode

    @State private var newLayerName: String = ""
    @State private var editingLayerID: UUID?
    @State private var editingName: String = ""

    public init(store: NotebookStore, ink: InkController, theme: CPHThemeMode) {
        self.store = store
        self.ink = ink
        self.theme = theme
    }

    private var palette: CPHPalette { CPHPalette.forTheme(theme) }

    public var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 8) {
                Image(systemName: "square.3.layers.3d")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.accent)
                Text("Page Layers")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                if let page = store.currentPage {
                    Text(verbatim: "\(page.layers.count) \(page.layers.count == 1 ? "layer" : "layers")")
                        .font(CPHFont.mono(10, weight: .semibold))
                        .foregroundStyle(palette.textMuted)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(palette.surfaceElevated))
                }
            }

            // Sleek Integrated Studio Input Bar (no harsh native blue focus ring)
            HStack(spacing: 6) {
                TextField("New layer name…", text: $newLayerName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.textPrimary)
                    .focusEffectDisabled()
                    .onSubmit { addNewLayer() }

                Button {
                    addNewLayer()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                        Text("Add")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .padding(.horizontal, 9)
                    .frame(height: 22)
                    .background(Capsule().fill(palette.accent))
                    .foregroundStyle(palette.accentInk)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
            }
            .padding(.leading, 10)
            .padding(.trailing, 4)
            .frame(height: 30)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(palette.border.opacity(0.9), lineWidth: 0.85)
            )

            if let page = store.currentPage {
                Text("Drawings, Tape, Text & Snapshots attach to the active layer.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textMuted)

                ScrollView {
                    VStack(spacing: 7) {
                        ForEach(Array(page.layers.enumerated().reversed()), id: \.element.id) { idx, layer in
                            layerRow(layer: layer, index: idx, totalCount: page.layers.count, activeID: page.activeLayerID)
                        }
                    }
                }
                .frame(maxHeight: 300)
            } else {
                Text("No page selected")
                    .font(.caption)
                    .foregroundStyle(palette.textMuted)
            }
        }
        .padding(14)
        .frame(minWidth: 280, idealWidth: 320, maxWidth: 360)
        .background(palette.surface)
    }

    private func addNewLayer() {
        let trimmed = newLayerName.trimmingCharacters(in: .whitespacesAndNewlines)
        store.addLayer(name: trimmed.isEmpty ? nil : trimmed)
        newLayerName = ""
    }

    private func layerRow(layer: NotebookLayer, index: Int, totalCount: Int, activeID: UUID) -> some View {
        let isActive = layer.id == activeID
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Button {
                    store.updateCurrentPage { $0.activeLayerID = layer.id }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: isActive ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(isActive ? palette.accent : palette.textMuted)
                        if editingLayerID == layer.id {
                            TextField("Layer name", text: $editingName, onCommit: {
                                store.renameLayer(id: layer.id, name: editingName)
                                editingLayerID = nil
                            })
                            .textFieldStyle(.plain)
                            .font(.system(size: 12.5, weight: .medium))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(palette.canvasBackground, in: RoundedRectangle(cornerRadius: 5))
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(palette.accent, lineWidth: 1))
                        } else {
                            Text(layer.name)
                                .font(.system(size: 12.5, weight: isActive ? .semibold : .medium))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                        }
                    }
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()

                Spacer(minLength: 4)

                HStack(spacing: 2) {
                    layerIconButton("pencil", active: editingLayerID == layer.id, help: "Rename Layer") {
                        editingLayerID = layer.id
                        editingName = layer.name
                    }

                    layerIconButton(
                        layer.isVisible ? "eye.fill" : "eye.slash",
                        active: false,
                        tint: layer.isVisible ? palette.textPrimary : palette.textMuted,
                        help: "Toggle Layer Visibility"
                    ) {
                        store.toggleLayerVisibility(id: layer.id)
                    }

                    layerIconButton(
                        layer.isLocked ? "lock.fill" : "lock.open",
                        active: false,
                        tint: layer.isLocked ? palette.accent : palette.textMuted,
                        help: "Lock / Unlock Layer"
                    ) {
                        store.toggleLayerLock(id: layer.id)
                    }
                }
            }

            HStack(spacing: 8) {
                Text(verbatim: "\(Int((layer.opacity * 100).rounded()))%")
                    .font(CPHFont.mono(10, weight: .semibold))
                    .foregroundStyle(palette.textMuted)
                    .frame(width: 34, alignment: .leading)

                Slider(
                    value: Binding(
                        get: { layer.opacity },
                        set: { store.setLayerOpacity(id: layer.id, opacity: $0) }
                    ),
                    in: 0.1...1.0
                )
                .tint(palette.accent)
                .controlSize(.mini)

                HStack(spacing: 2) {
                    layerIconButton("arrow.up", active: false, disabled: index >= totalCount - 1, help: "Move Layer Up") {
                        store.moveLayer(id: layer.id, offset: 1)
                    }

                    layerIconButton("arrow.down", active: false, disabled: index <= 0, help: "Move Layer Down") {
                        store.moveLayer(id: layer.id, offset: -1)
                    }

                    layerIconButton(
                        "trash",
                        active: false,
                        tint: totalCount > 1 ? Color.red.opacity(0.85) : palette.textMuted.opacity(0.35),
                        disabled: totalCount <= 1,
                        help: "Delete Layer"
                    ) {
                        store.deleteLayer(id: layer.id, ink: ink)
                    }
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(isActive ? palette.accent.opacity(0.11) : palette.surfaceElevated.opacity(0.75))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(isActive ? palette.accent.opacity(0.75) : palette.border.opacity(0.8), lineWidth: isActive ? 1.1 : 0.8)
        )
    }

    private func layerIconButton(
        _ icon: String,
        active: Bool,
        tint: Color? = nil,
        disabled: Bool = false,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(
                    disabled
                        ? palette.textMuted.opacity(0.32)
                        : (active ? palette.accent : (tint ?? palette.textSecondary))
                )
                .frame(width: 22, height: 22)
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
        .disabled(disabled)
        .help(help)
    }
}
