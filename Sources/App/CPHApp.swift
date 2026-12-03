import SwiftUI

@main
public struct CPHApp: App {
    @State private var workspace = AppWorkspaceState()
    @State private var ink = InkController()
    @State private var notebookStore = NotebookStore()
    @State private var graphStore = GraphEditorStore()
    @State private var matrixStore = MatrixStore()
    @State private var pointsStore = GeometryStore(storageKey: "points_scene_v1", seedPolygon: false)
    @State private var geometryStore = GeometryStore(storageKey: "geometry_scene_v1", seedPolygon: true)
    @State private var chessStore = ChessStore()

    public init() {}

    private var activeInkScope: String {
        switch workspace.activeModule {
        case .notebooks: return notebookStore.currentPage?.scopeKey ?? "nb_default"
        case .graph: return "graph_canvas"
        case .matrix: return "matrix_canvas"
        case .points: return "points_canvas"
        case .geometry: return "geometry_canvas"
        case .chess: return "chess_canvas"
        }
    }

    public var body: some Scene {
        WindowGroup {
            WorkspaceShellView(
                workspace: workspace,
                ink: ink,
                notebookStore: notebookStore,
                graphStore: graphStore,
                matrixStore: matrixStore,
                pointsStore: pointsStore,
                geometryStore: geometryStore,
                chessStore: chessStore
            )
            #if os(macOS)
            .frame(minWidth: 900, minHeight: 620)
            #endif
        }
        .commands {
            CommandMenu("Modules") {
                ForEach(CPHModule.allCases) { mod in
                    Button(mod.fullTitle) {
                        workspace.activeModule = mod
                    }
                    .keyboardShortcut(KeyEquivalent(Character(mod.shortcutDigit)), modifiers: .command)
                }
            }

            CommandMenu("Canvas & Ink") {
                Button("Full Display Mode") {
                    withAnimation(.snappy(duration: 0.22)) {
                        workspace.toggleFullDisplayMode()
                    }
                }
                .keyboardShortcut("f", modifiers: [.command, .shift])

                #if os(macOS)
                Button("Toggle Native Mac Full Screen") {
                    workspace.toggleMacNativeFullScreen()
                }
                .keyboardShortcut("f", modifiers: [.command, .control])
                #endif

                Button("Toggle Sidebar") {
                    workspace.isSidebarVisible.toggle()
                }
                .keyboardShortcut("b", modifiers: .command)

                Button("Toggle 0-idx / 1-idx") {
                    workspace.toggleIndexingBase()
                }
                .keyboardShortcut("i", modifiers: .command)

                Divider()

                Button("Fountain Pen") { ink.selectTool(.fountainPen) }
                    .keyboardShortcut("p", modifiers: [.command, .shift])

                Button("Pencil") { ink.selectTool(.pencil) }
                Button("Highlighter") { ink.selectTool(.highlighter) }
                Button("Tape (Active Recall)") { ink.selectTool(.tape) }

                Button("Laser Pointer") { ink.selectTool(.laser) }
                    .keyboardShortcut("l", modifiers: [.command, .shift])

                Button("Eraser") { ink.selectTool(.eraser) }
                    .keyboardShortcut("e", modifiers: [.command, .shift])

                Divider()

                Button("Undo Ink") { ink.undo(scope: activeInkScope) }
                    .keyboardShortcut("z", modifiers: [.command, .option])

                Button("Redo Ink") { ink.redo(scope: activeInkScope) }
                    .keyboardShortcut("z", modifiers: [.command, .option, .shift])
            }
        }
    }
}
