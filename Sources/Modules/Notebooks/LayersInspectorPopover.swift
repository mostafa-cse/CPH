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
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Page Layers", systemImage: "square.3.layers.3d")
                    .font(.headline)
                Spacer()
                Button {
                    let trimmed = newLayerName.trimmingCharacters(in: .whitespacesAndNewlines)
                    store.addLayer(name: trimmed.isEmpty ? nil : trimmed)
                    newLayerName = ""
                } label: {
                    Label("Add", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }

            if let page = store.currentPage {
                Text("Drawings, Tape, Text & Snapshots attach to the active layer.")
                    .font(.caption)
                    .foregroundStyle(palette.textMuted)

                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(Array(page.layers.enumerated().reversed()), id: \.element.id) { idx, layer in
                            layerRow(layer: layer, index: idx, totalCount: page.layers.count, activeID: page.activeLayerID)
                        }
                    }
                }
                .frame(maxHeight: 300)
            } else {
                Text("No page selected")
                    .foregroundStyle(palette.textMuted)
            }
        }
        .padding(14)
        .frame(width: 320)
    }

    private func layerRow(layer: NotebookLayer, index: Int, totalCount: Int, activeID: UUID) -> some View {
        let isActive = layer.id == activeID
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Button {
                    store.updateCurrentPage { $0.activeLayerID = layer.id }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isActive ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isActive ? palette.accent : palette.textMuted)
                        if editingLayerID == layer.id {
                            TextField("Layer name", text: $editingName, onCommit: {
                                store.renameLayer(id: layer.id, name: editingName)
                                editingLayerID = nil
                            })
                            .textFieldStyle(.roundedBorder)
                            .font(.subheadline)
                        } else {
                            Text(layer.name)
                                .font(.subheadline.weight(isActive ? .semibold : .regular))
                                .lineLimit(1)
                        }
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    editingLayerID = layer.id
                    editingName = layer.name
                } label: {
                    Image(systemName: "pencil")
                        .font(.caption)
                }
                .buttonStyle(.borderless)

                Button {
                    store.toggleLayerVisibility(id: layer.id)
                } label: {
                    Image(systemName: layer.isVisible ? "eye.fill" : "eye.slash")
                        .foregroundStyle(layer.isVisible ? palette.textPrimary : palette.textMuted)
                }
                .buttonStyle(.borderless)
                .help("Toggle Layer Visibility")

                Button {
                    store.toggleLayerLock(id: layer.id)
                } label: {
                    Image(systemName: layer.isLocked ? "lock.fill" : "lock.open")
                        .foregroundStyle(layer.isLocked ? Color(hex: "#F59E0B") : palette.textMuted)
                }
                .buttonStyle(.borderless)
                .help("Lock / Unlock Layer")
            }

            HStack(spacing: 8) {
                Text("Opacity \(Int(layer.opacity * 100))%")
                    .font(CPHFont.mono(10))
                    .foregroundStyle(palette.textMuted)
                Slider(
                    value: Binding(
                        get: { layer.opacity },
                        set: { store.setLayerOpacity(id: layer.id, opacity: $0) }
                    ),
                    in: 0.1...1.0
                )
                .controlSize(.mini)

                Button {
                    store.moveLayer(id: layer.id, offset: 1)
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.caption2)
                }
                .buttonStyle(.borderless)
                .disabled(index >= totalCount - 1)

                Button {
                    store.moveLayer(id: layer.id, offset: -1)
                } label: {
                    Image(systemName: "arrow.down")
                        .font(.caption2)
                }
                .buttonStyle(.borderless)
                .disabled(index <= 0)

                Button(role: .destructive) {
                    store.deleteLayer(id: layer.id, ink: ink)
                } label: {
                    Image(systemName: "trash")
                        .font(.caption2)
                }
                .buttonStyle(.borderless)
                .disabled(totalCount <= 1)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isActive ? palette.accent.opacity(0.14) : palette.surfaceElevated.opacity(0.7))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(isActive ? palette.accent : palette.border, lineWidth: 1)
        )
    }
}
