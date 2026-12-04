# CPH — Competitive Programming Helper (iPadOS & macOS)

A lightweight, zero-dependency native SwiftUI + PencilKit workspace for **iPadOS 17+** and **macOS 14+** (iPad and Mac only) uniting six competitive programming tools with shared **Pen, Pencil, Highlighter, Eraser, Lasso, Tape, and 120Hz Laser Pointer** instrumentation and **Full Display Mode** across every module:

1. **Notebooks (Noteful Official Style)** — Book-cover library (Grid & List), Folders, nested `#tags`, favorites, search, multi-page rulings (Dotted, Square Grid, Lined, Isometric, Blank), Fixed Page Size presets + Custom `W×H` with **Page Size Lock**, **Zoom Lock** at any specific percentage, scroll-down **Pull-to-Add-Page** continuation, Page Overview grid with Bookmarks filter & reordering, per-page independent **Layers** (visibility, lock, reorder, opacity), cached 2x `PDFKit` import & markup, Active-Recall **Tape** (with Reveal/Cover All), 1-tap CP Note Templates, rich Text/Code cards, EMA-smoothed Fountain Pen & shape snap, Apple `PencilKit` support on iPadOS, 2x PNG Export, and embedded Visualizer Snapshots.
2. **Graph Editor** — Full parity with `graph-editor/graph-editor.github.io`: two-way live parser (edge lists, node weights `SRC [100]`, primed labels `1'`, LeetCode 2D arrays, 1D parent arrays, parent/child arrays, adjacency matrices, adjacency lists, multi-testcases), 7 generators, 6 layouts, all 17 step-by-step algorithm visualizers, draggable notes, and C++/Python/LeetCode export.
3. **Matrix & Grid Visualizer** — Full parity with `trace-matrix/trace-matrix.github.io` GridVisualizer: multi-grid & chessboard canvas (`1×1`..`100×100`), global `0-idx` / `1-idx` / `Rev` indexing, string-preserving cells, submatrix stats with arbitrary-precision `CPBigInt` XOR & GCD, 2D Prefix Sums, Diff Array, Heatmap, 2D Kadane, Sliding Window, BFS, Dijkstra, Components, DP Min Path / Ways, Spiral, Ring Layers, and C++ export.
4. **Points Visualizer** — Infinite coordinate plane with integer lattice snapping, Y-up/Y-down toggle, point transforms, $L_1 / L_2 / L_\infty$ metrics, closest pair, polar sort, and optional plane sync with Geometry.
5. **Geometry Visualizer** — Andrew's Monotone Chain Convex Hull (strict & collinear), Shoelace & Pick's Theorem ($A = I + B/2 - 1$), Welzl's Minimum Enclosing Circle, segment intersections, point-in-polygon, and interactive circle/segment drawing & erasing.
6. **Chess & Boards Visualizer** — Multi-board `1×1`..`30×30` canvas, FEN / compact grid / algebraic (`d5 Q`) / numeric coordinate sync, Piece BFS & shortest-path arrows, Attack & Safe Map, obstacle-aware N-Queens solution browser, Max Non-Attacking Rooks (bipartite matching), and Warnsdorff's Knight's Tour.

## Building, Testing & Installing (macOS & iPadOS)

### Pre-Built macOS & iPadOS Installers (GitHub Actions)
Every push to `main` runs the **macOS 15 Xcode CI workflow** ([build-macos-installer.yml](.github/workflows/build-macos-installer.yml)) to execute `CPHCoreTests` on both macOS and iPadOS Simulator and publish downloadable installer artifacts:
- **`CPH-Installer.pkg`** — Standard macOS GUI Installer wizard (installs `CPH.app` into `/Applications`).
- **`CPH.dmg`** — Drag-and-drop macOS disk image (`CPH.app` → `Applications`).
- **`CPH-iPadOS.ipa`** — iPadOS app package (install via AltStore, SideStore, Sideloadly, TrollStore, Apple Configurator, or Xcode Devices).
- **`SHA256SUMS.txt`** — Artifact checksums.

*(Note: Unsigned/ad-hoc CI builds on macOS may require Right-Click → Open or `xattr -cr /Applications/CPH.app` on first launch if Gatekeeper prompts.)*

### Building Installers Locally
1. **Build all available installers** (`dist/CPH.dmg`, `dist/CPH-Installer.pkg`, and `dist/CPH-iPadOS.ipa` when Xcode is installed):
   ```bash
   ./scripts/build-all-installers.sh
   ```
   - `scripts/build-macos-installer.sh` works with **either** full Xcode (`xcodebuild`) **or** macOS Command Line Tools (`swiftc` + `iconutil` + `pkgbuild` + `productbuild` + `hdiutil`).
   - `scripts/build-ipados-installer.sh` requires full Xcode (`iPhoneOS.sdk`) and produces `dist/CPH-iPadOS.ipa`.
2. **App Store Connect / Developer ID Signed Builds**:
   ```bash
   # Signed macOS DMG & PKG
   SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
   PKG_SIGN_IDENTITY="Developer ID Installer: Your Name (TEAMID)" \
   ./scripts/build-macos-installer.sh

   # Signed iPadOS App Store IPA
   DEVELOPMENT_TEAM="TEAMID" EXPORT_METHOD="app-store-connect" \
   ./scripts/build-ipados-installer.sh
   ```
3. **Run unit tests in Xcode (`⌘U`) or via CLI**:
   ```bash
   xcodebuild test -project CPH.xcodeproj -scheme CPH -destination 'platform=macOS'
   xcodebuild test -project CPH.xcodeproj -scheme CPH -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)'
   ```
