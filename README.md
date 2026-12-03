# CPH — Competitive Programming Helper (iPadOS & macOS)

A lightweight, zero-dependency native SwiftUI + PencilKit workspace for **iPadOS 17+** and **macOS 14+** (iPad and Mac only) uniting six competitive programming tools with shared **Pen, Pencil, Highlighter, Eraser, Lasso, Tape, and 120Hz Laser Pointer** instrumentation:

1. **Notebooks (Noteful-style)** — Folders, nested `#tags`, favorites, search, multi-page templates (Dotted, Square Grid, Lined, Isometric, Blank), per-page independent **Layers** (visibility, lock, reorder, opacity), `PDFKit` problem import & markup, Active-Recall **Tape**, shape snap, Apple `PencilKit` support on iPadOS, and embedded Visualizer Snapshots.
2. **Graph Editor** — Full parity with `graph-editor/graph-editor.github.io`: two-way live parser (edge lists, node weights `SRC [100]`, primed labels `1'`, LeetCode 2D arrays, 1D parent arrays, parent/child arrays, adjacency matrices, adjacency lists, multi-testcases), 7 generators, 6 layouts, all 17 step-by-step algorithm visualizers, and C++/Python/LeetCode export.
3. **Matrix & Grid Visualizer** — Full parity with `trace-matrix/trace-matrix.github.io` GridVisualizer: multi-grid & chessboard canvas (`1×1`..`100×100`), global `0-idx` / `1-idx` / `Rev` indexing, string-preserving cells, submatrix stats with arbitrary-precision `CPBigInt` XOR & GCD, 2D Prefix Sums, Diff Array, Heatmap, 2D Kadane, Sliding Window, BFS, Dijkstra, Components, DP Min Path / Ways, Spiral, Ring Layers, and C++ export.
4. **Points Visualizer** — Infinite coordinate plane with integer lattice snapping, Y-up/Y-down toggle, point transforms, $L_1 / L_2 / L_\infty$ metrics, closest pair, polar sort, and optional plane sync with Geometry.
5. **Geometry Visualizer** — Andrew's Monotone Chain Convex Hull (strict & collinear), Shoelace & Pick's Theorem ($A = I + B/2 - 1$), Welzl's Minimum Enclosing Circle, segment intersections, point-in-polygon, and interactive circle/segment drawing.
6. **Chess & Boards Visualizer** — Multi-board `1×1`..`30×30` canvas, FEN / compact grid / algebraic (`d5 Q`) / numeric coordinate sync, Piece BFS & shortest-path arrows, Attack & Safe Map, obstacle-aware N-Queens solution browser, Max Non-Attacking Rooks (bipartite matching), and Warnsdorff's Knight's Tour.

## Building, Testing & Installing (macOS / iPadOS)

### Pre-Built macOS GUI Installers (GitHub Actions)
Every push to `main` runs the **macOS 15 Xcode CI workflow** ([build-macos-installer.yml](.github/workflows/build-macos-installer.yml)) to run `CPHCoreTests` on both macOS and iPadOS Simulator and produce downloadable artifacts:
- **`CPH-Installer.pkg`** — Standard macOS GUI Installer wizard (installs `CPH.app` into `/Applications`).
- **`CPH.dmg`** — Drag-and-drop macOS disk image.

*(Note: Unsigned CI builds may require Right-Click → Open or `xattr -cr /Applications/CPH.app` on first launch if Gatekeeper prompts.)*

### Building Locally on macOS
1. Open `CPH.xcodeproj` in Xcode 15.4+ on macOS (or regenerate with `xcodegen generate` from `project.yml`).
2. Select the `CPH` scheme and run on **My Mac** or any **iPad Simulator / iPad Device**.
3. Build local GUI installers (`dist/CPH.dmg` and `dist/CPH-Installer.pkg`):
   ```bash
   ./scripts/build-macos-installer.sh
   ```
4. Run unit tests (`⌘U`) or via CLI on macOS:
   ```bash
   xcodebuild test -project CPH.xcodeproj -scheme CPH -destination 'platform=macOS'
   xcodebuild test -project CPH.xcodeproj -scheme CPH -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)'
   ```
