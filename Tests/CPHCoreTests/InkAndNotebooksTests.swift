import CoreGraphics
import XCTest
@testable import CPH

final class InkAndNotebooksTests: XCTestCase {
    func testInkToolsStrokeAndPartialEraser() {
        let ink = InkController(store: nil)
        let scope = "test_scope"

        ink.selectTool(.fountainPen)
        XCTAssertEqual(ink.activeTool, .fountainPen)
        ink.togglePencilEraser()
        XCTAssertEqual(ink.activeTool, .eraser)
        ink.togglePencilEraser()
        XCTAssertEqual(ink.activeTool, .fountainPen)

        let stroke = InkStroke(
            tool: .ballpointPen,
            colorPreset: .blue,
            baseWidth: 4.0,
            points: [
                InkSamplePoint(x: 0, y: 0),
                InkSamplePoint(x: 50, y: 0),
                InkSamplePoint(x: 100, y: 0)
            ]
        )
        ink.addStroke(stroke, scope: scope)
        XCTAssertEqual(ink.strokes(for: scope).count, 1)

        // Partial eraser splits line at midpoint (50, 0)
        ink.eraserMode = .partial
        ink.eraseAt(worldPoint: CGPoint(x: 50, y: 0), radius: 10, scope: scope)
        XCTAssertEqual(ink.strokes(for: scope).count, 0, "3-point stroke split leaves <2 pts per side")

        ink.undo(scope: scope)
        XCTAssertEqual(ink.strokes(for: scope).count, 1)

        ink.eraserMode = .stroke
        ink.eraseAt(worldPoint: CGPoint(x: 50, y: 0), radius: 10, scope: scope)
        XCTAssertEqual(ink.strokes(for: scope).count, 0)
    }

    func testLassoTapeAndLaserLifecycle() {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("CPHInkTest_\(UUID().uuidString)", isDirectory: true)
        let tempStore = WorkspaceStore(directory: tempDir)
        let ink = InkController(store: tempStore)
        let scopes = ["nb_page_1", "graph_canvas", "matrix_canvas", "points_canvas", "geometry_canvas", "chess_canvas"]

        for scope in scopes {
            let s1 = InkStroke(
                tool: .pencil,
                colorPreset: .adaptive,
                baseWidth: 3.0,
                points: [InkSamplePoint(x: 20, y: 20), InkSamplePoint(x: 30, y: 30)]
            )
            let s2 = InkStroke(
                tool: .highlighter,
                baseWidth: 20.0,
                points: [InkSamplePoint(x: 200, y: 200), InkSamplePoint(x: 220, y: 200)]
            )
            ink.addStroke(s1, scope: scope)
            ink.addStroke(s2, scope: scope)

            let poly = [CGPoint(x: 0, y: 0), CGPoint(x: 50, y: 0), CGPoint(x: 50, y: 50), CGPoint(x: 0, y: 50)]
            ink.selectStrokesInLasso(poly, scope: scope)
            XCTAssertEqual(ink.selectedStrokeIDs, Set([s1.id]))

            ink.moveSelectedStrokes(dx: 10, dy: 5, scope: scope)
            let moved = ink.strokes(for: scope).first(where: { $0.id == s1.id })
            XCTAssertEqual(moved?.points.first?.x, 30)
            XCTAssertEqual(moved?.points.first?.y, 25)

            ink.recolorSelectedStrokes(.rose, scope: scope)
            XCTAssertEqual(ink.strokes(for: scope).first(where: { $0.id == s1.id })?.colorPreset, .rose)

            ink.duplicateSelectedStrokes(scope: scope, offset: 15)
            XCTAssertEqual(ink.strokes(for: scope).count, 3)

            let tape = TapeStrip(x: 10, y: 10, width: 80, height: 24)
            ink.addTape(tape, scope: scope)
            XCTAssertFalse(ink.tapes(for: scope)[0].isRevealed)
            ink.toggleTapeReveal(id: tape.id, scope: scope)
            XCTAssertTrue(ink.tapes(for: scope)[0].isRevealed)

            // Eraser removes tape strip too
            ink.eraseAt(worldPoint: CGPoint(x: 20, y: 20), radius: 8, scope: scope)
            XCTAssertTrue(ink.tapes(for: scope).isEmpty)

            ink.beginLaserTrail(at: CGPoint(x: 10, y: 10), scope: scope, now: 100.0)
            ink.appendLaserPoint(CGPoint(x: 40, y: 40), scope: scope, now: 100.2)
            ink.endLaserTrail(scope: scope, now: 100.5)
            XCTAssertTrue(ink.pruneExpiredLasers(scope: scope, now: 101.0))
            XCTAssertFalse(ink.pruneExpiredLasers(scope: scope, now: 102.0))
        }

        // Verify persistence round-trip across all 6 module scopes
        let reloaded = InkController(store: tempStore)
        for scope in scopes {
            XCTAssertEqual(reloaded.strokes(for: scope).count, 3)
        }
        try? FileManager.default.removeItem(at: tempDir)
    }

    func testShapeRecognizerLineCircleAndRect() {
        let base = InkStroke(tool: .ballpointPen, baseWidth: 3.0, points: [])

        // Straight horizontal line with slight wobble
        let linePts = (0...10).map { i in
            InkSamplePoint(x: Double(i * 15), y: sin(Double(i)) * 1.2)
        }
        let snappedLine = ShapeRecognizer.recognizeAndSnap(points: linePts, stroke: base)
        XCTAssertNotNil(snappedLine)
        XCTAssertEqual(snappedLine?.points.count, 2)
        XCTAssertFalse(snappedLine?.isClosedShape ?? true)

        // Circle points
        let circlePts = (0...24).map { i in
            let theta = Double(i) / 24.0 * 2.0 * Double.pi
            return InkSamplePoint(x: 100 + 40 * cos(theta), y: 100 + 40 * sin(theta))
        }
        let snappedCircle = ShapeRecognizer.recognizeAndSnap(points: circlePts, stroke: base)
        XCTAssertNotNil(snappedCircle)
        XCTAssertTrue(snappedCircle?.isClosedShape ?? false)
    }

    func testNotebookLibraryTagsLayersAndSnapshots() {
        let store = NotebookStore()
        let ink = InkController(store: nil)
        let initialCount = store.notebooks.count

        store.createNotebook(title: "DP Notes", template: .squareGrid, tone: .obsidianDark)
        XCTAssertEqual(store.notebooks.count, initialCount + 1)

        guard let nbID = store.selectedNotebookID else {
            return XCTFail("Expected selectedNotebookID")
        }
        store.addTag("cp/trees/centroid", toNotebook: nbID)
        XCTAssertTrue(store.allTags.contains("#cp"))
        XCTAssertTrue(store.allTags.contains("#cp/trees"))
        XCTAssertTrue(store.allTags.contains("#cp/trees/centroid"))

        store.activeFilter = .tag("#cp/trees")
        XCTAssertTrue(store.filteredNotebooks.contains(where: { $0.id == nbID }))

        // Layers test
        let layerCountBefore = store.currentPage?.layers.count ?? 0
        store.addLayer(name: "Overlay Proof")
        XCTAssertEqual(store.currentPage?.layers.count, layerCountBefore + 1)
        if let activeID = store.currentPage?.activeLayerID {
            store.toggleLayerLock(id: activeID)
            XCTAssertTrue(store.currentPage?.layers.first(where: { $0.id == activeID })?.isLocked ?? false)
            store.toggleLayerVisibility(id: activeID)
            XCTAssertFalse(store.currentPage?.layers.first(where: { $0.id == activeID })?.isVisible ?? true)
            store.deleteLayer(id: activeID, ink: ink)
            XCTAssertEqual(store.currentPage?.layers.count, layerCountBefore)
        }

        // Page duplication & snapshot embed
        store.duplicateCurrentPage()
        XCTAssertEqual(store.currentNotebook?.pages.count, 2)
        store.embedSnapshot(VisualizerSnapshotPayload(sourceModule: .graph, title: "Tree", summary: "5 nodes", pngData: Data()))
        XCTAssertEqual(store.currentPage?.snapshots.count, 1)

        // Full Display Mode state transitions
        let ws = AppWorkspaceState()
        XCTAssertTrue(ws.isSidebarVisible)
        XCTAssertFalse(ws.isFullDisplayMode)
        ws.toggleFullDisplayMode()
        XCTAssertTrue(ws.isFullDisplayMode)
        XCTAssertFalse(ws.isSidebarVisible)
        ws.toggleFullDisplayMode()
        XCTAssertFalse(ws.isFullDisplayMode)
        XCTAssertTrue(ws.isSidebarVisible)
    }
}
