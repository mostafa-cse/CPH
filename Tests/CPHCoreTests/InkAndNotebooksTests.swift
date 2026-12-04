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
        let origScope = store.currentPage!.scopeKey
        ink.addStroke(
            InkStroke(tool: .fountainPen, baseWidth: 4.0, points: [InkSamplePoint(x: 10, y: 10), InkSamplePoint(x: 40, y: 40)]),
            scope: origScope
        )
        store.duplicateCurrentPage(ink: ink)
        XCTAssertEqual(store.currentNotebook?.pages.count, 2)
        let dupScope = store.currentPage!.scopeKey
        XCTAssertEqual(ink.strokes(for: dupScope).count, 1, "Duplicated page should preserve vector ink")

        // Locked & hidden layer protection for eraser and lasso
        let lockedLayer = UUID()
        let unlockedLayer = UUID()
        let lockScope = "layer_protect_scope"
        let lockedStroke = InkStroke(layerId: lockedLayer, tool: .ballpointPen, baseWidth: 4.0, points: [InkSamplePoint(x: 10, y: 10), InkSamplePoint(x: 30, y: 10)])
        let unlockedStroke = InkStroke(layerId: unlockedLayer, tool: .ballpointPen, baseWidth: 4.0, points: [InkSamplePoint(x: 10, y: 10), InkSamplePoint(x: 30, y: 10)])
        ink.addStroke(lockedStroke, scope: lockScope)
        ink.addStroke(unlockedStroke, scope: lockScope)
        ink.selectStrokesInLasso([CGPoint(x: 0, y: 0), CGPoint(x: 40, y: 0), CGPoint(x: 40, y: 20), CGPoint(x: 0, y: 20)], scope: lockScope, lockedLayerIDs: [lockedLayer])
        XCTAssertEqual(ink.selectedStrokeIDs, Set([unlockedStroke.id]))
        ink.eraseAt(worldPoint: CGPoint(x: 20, y: 10), radius: 8, scope: lockScope, lockedLayerIDs: [lockedLayer])
        XCTAssertEqual(ink.strokes(for: lockScope).map(\.id), [lockedStroke.id])

        store.embedSnapshot(VisualizerSnapshotPayload(sourceModule: .graph, title: "Tree", summary: "5 nodes", pngData: Data()))
        XCTAssertEqual(store.currentPage?.snapshots.count, 1)

        // New Notebook features: rename, folders, page reorder, size presets, CP templates, tape reveal all
        store.renameNotebook(id: nbID, title: "DP & Graphs Master")
        XCTAssertEqual(store.currentNotebook?.title, "DP & Graphs Master")
        store.createFolder(name: "ICPC Finals")
        if let fid = store.folders.last?.id {
            store.moveNotebook(id: nbID, toFolder: fid)
            XCTAssertEqual(store.currentNotebook?.folderID, fid)
            store.renameFolder(id: fid, name: "ICPC World Finals")
            XCTAssertEqual(store.folders.last?.name, "ICPC World Finals")

            // Nested subfolder + creating file strictly inside selected subfolder (VS Code style)
            let sub = store.createFolder(name: "Graphs", parentID: fid)
            XCTAssertEqual(sub?.parentID, fid)
            XCTAssertEqual(store.selectedFolderID, sub?.id)
            let nestedFile = store.createNotebook(title: "Tarjan SCC Notes")
            XCTAssertEqual(nestedFile.folderID, sub?.id)
            XCTAssertEqual(store.childFolders(of: fid).map(\.name), ["Graphs"])
            XCTAssertEqual(store.notebooks(in: sub?.id).map(\.title), ["Tarjan SCC Notes"])

            // Deleting parent folder cascades cleanly without losing notebooks
            store.deleteFolder(id: fid)
            XCTAssertNil(store.notebooks.first(where: { $0.id == nbID })?.folderID)
            XCTAssertNil(store.notebooks.first(where: { $0.id == nestedFile.id })?.folderID)
            store.selectedNotebookID = nbID
            store.selectedPageIndex = max(0, (store.currentNotebook?.pages.count ?? 1) - 1)
        }
        store.setCurrentPageSize(.widescreen16x9)
        XCTAssertEqual(store.currentPage?.width, 1440)
        XCTAssertEqual(store.currentPage?.height, 810)

        // Custom fixed page size + size lock prevents accidental resize & propagates to newly added pages
        XCTAssertTrue(store.setCurrentPageCustomSize(width: 1100, height: 1500))
        XCTAssertEqual(store.currentPage?.width, 1100)
        XCTAssertEqual(store.currentPage?.height, 1500)
        store.toggleCurrentPageSizeLock()
        XCTAssertTrue(store.currentPage?.isPageSizeLocked ?? false)
        XCTAssertFalse(store.setCurrentPageSize(.square))
        XCTAssertEqual(store.currentPage?.width, 1100)
        store.addPage()
        XCTAssertEqual(store.currentPage?.width, 1100)
        XCTAssertEqual(store.currentPage?.height, 1500)
        XCTAssertTrue(store.currentPage?.isPageSizeLocked ?? false)
        store.toggleCurrentPageSizeLock()
        XCTAssertFalse(store.currentPage?.isPageSizeLocked ?? true)
        let boxesBefore = store.currentPage?.textBoxes.count ?? 0
        store.applyCPTemplate(.dpRecurrence)
        XCTAssertEqual(store.currentPage?.textBoxes.count, boxesBefore + 2)
        store.movePage(from: store.selectedPageIndex, offset: -1)
        XCTAssertEqual(store.selectedPageIndex, 1)

        // Direct position jump (move page 2 -> 0) and cross-notebook page move preserving ink scope
        let pageCountBeforeMove = store.currentNotebook?.pages.count ?? 0
        XCTAssertGreaterThanOrEqual(pageCountBeforeMove, 3)
        let lastPageID = store.currentNotebook!.pages.last!.id
        store.movePage(from: pageCountBeforeMove - 1, to: 0)
        XCTAssertEqual(store.currentNotebook?.pages.first?.id, lastPageID)

        let movedScope = store.currentNotebook!.pages[0].scopeKey
        let strokesBeforeMove = ink.strokes(for: movedScope).count
        ink.addStroke(
            InkStroke(
                tool: .fountainPen,
                colorPreset: .blue,
                baseWidth: 2.0,
                points: [InkSamplePoint(x: 10, y: 10), InkSamplePoint(x: 40, y: 40)]
            ),
            scope: movedScope
        )
        let destNotebook = store.notebooks.first(where: { $0.id != store.selectedNotebookID })!
        let destCountBefore = destNotebook.pages.count
        XCTAssertTrue(store.movePage(at: 0, toNotebook: destNotebook.id))
        let updatedDest = store.notebooks.first(where: { $0.id == destNotebook.id })!
        XCTAssertEqual(updatedDest.pages.count, destCountBefore + 1)
        XCTAssertEqual(updatedDest.pages.last?.id, lastPageID)
        XCTAssertEqual(ink.strokes(for: updatedDest.pages.last!.scopeKey).count, strokesBeforeMove + 1)

        // Moving the only page from a 1-page notebook leaves a fresh blank page behind
        let soloNB = store.createNotebook(title: "Solo Page NB")
        XCTAssertEqual(store.currentNotebook?.id, soloNB.id)
        XCTAssertEqual(store.currentNotebook?.pages.count, 1)
        let soloPageID = store.currentNotebook!.pages[0].id
        XCTAssertTrue(store.movePage(at: 0, toNotebook: destNotebook.id))
        XCTAssertEqual(store.currentNotebook?.pages.count, 1)
        XCTAssertTrue(store.currentNotebook?.pages[0].id != soloPageID)
        XCTAssertEqual(store.notebooks.first(where: { $0.id == destNotebook.id })?.pages.last?.id, soloPageID)

        let tapeScope = "tape_all_scope"
        ink.addTape(TapeStrip(x: 0, y: 0, width: 50, height: 20), scope: tapeScope)
        ink.addTape(TapeStrip(x: 60, y: 0, width: 50, height: 20), scope: tapeScope)
        ink.setAllTapesRevealed(true, scope: tapeScope)
        XCTAssertTrue(ink.tapes(for: tapeScope).allSatisfy(\.isRevealed))
        ink.setAllTapesRevealed(false, scope: tapeScope)
        XCTAssertTrue(ink.tapes(for: tapeScope).allSatisfy { !$0.isRevealed })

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

    func testNotebookTemplatesLayersSnapshotsAndWorkspace() {
        let ink = InkController()
        let store = NotebookStore()
        let doc = store.createNotebook(title: "Audit NB")
        store.selectedNotebookID = doc.id
        store.toggleFavorite(id: doc.id)
        XCTAssertTrue(store.currentNotebook?.isFavorite ?? false)
        store.renameNotebook(id: doc.id, title: "Verified NB")
        XCTAssertEqual(store.currentNotebook?.title, "Verified NB")
        store.setNotebookCoverColor(id: doc.id, hex: "#10B981")
        XCTAssertEqual(store.currentNotebook?.coverColorHex, "#10B981")

        store.addTag("dp", toNotebook: doc.id)
        XCTAssertTrue(store.currentNotebook?.tags.contains("#dp") ?? false)
        store.removeTag("#dp", fromNotebook: doc.id)
        XCTAssertFalse(store.currentNotebook?.tags.contains("#dp") ?? true)

        // All CP templates insert expected structured notes/grids without crashing
        for tpl in NotebookCPTemplate.allCases {
            store.applyCPTemplate(tpl)
        }
        XCTAssertTrue((store.currentPage?.textBoxes.count ?? 0) > 0)

        // Snapshots embed into active layer and clean up when layer deleted
        store.addLayer(name: "Overlay")
        let overlayID = store.currentPage!.activeLayerID
        store.embedSnapshot(VisualizerSnapshotPayload(
            sourceModule: .chess,
            title: "Board 1",
            summary: "8×8",
            pngData: Data([0x89, 0x50, 0x4E, 0x47])
        ))
        XCTAssertEqual(store.currentPage?.snapshots.last?.layerId, overlayID)
        store.deleteLayer(id: overlayID, ink: ink)
        XCTAssertTrue(store.currentPage?.snapshots.allSatisfy { $0.layerId != overlayID } ?? false)

        // Deleting a page before selectedPageIndex keeps selected page aligned
        store.addPage()
        store.addPage()
        let keepID = store.currentNotebook!.pages.last!.id
        store.selectedPageIndex = store.currentNotebook!.pages.count - 1
        store.deletePage(at: 0, ink: ink)
        XCTAssertEqual(store.currentPage?.id, keepID)

        // Ink undo/redo/clearScope roundtrip
        let sc = "audit_scope"
        ink.clearScope(sc)
        ink.addStroke(
            InkStroke(tool: .highlighter, colorPreset: .amber, baseWidth: 10, points: [
                InkSamplePoint(x: 0, y: 0), InkSamplePoint(x: 50, y: 20)
            ]),
            scope: sc
        )
        XCTAssertEqual(ink.strokes(for: sc).count, 1)
        XCTAssertTrue(ink.canUndo(scope: sc))
        ink.undo(scope: sc)
        XCTAssertEqual(ink.strokes(for: sc).count, 0)
        XCTAssertTrue(ink.canRedo(scope: sc))
        ink.redo(scope: sc)
        XCTAssertEqual(ink.strokes(for: sc).count, 1)

        // Platform default for Apple Pencil Only + transient pencil activity tracking
        let isolatedInk = InkController(store: nil)
        #if os(iOS)
        XCTAssertTrue(isolatedInk.pencilOnlyDraws)
        #else
        XCTAssertFalse(isolatedInk.pencilOnlyDraws)
        #endif
        isolatedInk.isActivelyDrawingWithPencil = true
        XCTAssertTrue(isolatedInk.isActivelyDrawingWithPencil)
    }
}
