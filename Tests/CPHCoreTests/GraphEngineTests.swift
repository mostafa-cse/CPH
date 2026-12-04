import XCTest
@testable import CPH

final class GraphEngineTests: XCTestCase {
    func testLeetCodeAndParentArrayParsing() {
        let lc = GraphParsers.parse(rawText: "edges = [[0,1,5],[1,2,3]]", settings: GraphSettings())
        XCTAssertEqual(lc.data.nodes.count, 3)
        XCTAssertEqual(lc.data.edges.count, 2)
        XCTAssertTrue(lc.settings.isWeighted)

        let pa = GraphParsers.parse(rawText: "parent = [-1, 0, 0, 1, 1]", settings: GraphSettings())
        XCTAssertEqual(pa.data.nodes.count, 5)
        XCTAssertEqual(pa.data.edges.count, 4)
        XCTAssertTrue(pa.settings.isZeroIndexed)
        XCTAssertEqual(pa.settings.treeRootId, "0")
    }

    func testAdjacencyMatrixAndListAndNodeWeights() {
        let adjList = GraphParsers.parse(rawText: "1: 2 3\n2: 4\nSRC [100]\n1' 2'", settings: GraphSettings())
        XCTAssertTrue(adjList.data.nodes.contains(where: { $0.id == "SRC" && $0.weight == "100" }))
        XCTAssertTrue(adjList.data.nodes.contains(where: { $0.id == "1'" }))

        let adjMat = GraphParsers.parse(rawText: "0 1 0 0\n1 0 1 0\n0 1 0 1\n0 0 1 0", settings: GraphSettings())
        XCTAssertEqual(adjMat.data.nodes.count, 4)
        XCTAssertEqual(adjMat.data.edges.count, 3)
        XCTAssertFalse(adjMat.settings.isDirected)
    }

    func testMultiTestcaseDetection() {
        let raw = """
        2
        3 2
        1 2
        2 3
        4 3
        1 2
        2 3
        3 4
        """
        let cases = GraphParsers.detectMultiTestcases(raw)
        XCTAssertEqual(cases?.count, 2)
    }

    func testAll17AlgorithmsProduceSteps() {
        let input = "1 2 4\n1 3 2\n2 4 5\n3 4 1\n3 5 7"
        let parsed = GraphParsers.parse(rawText: input, settings: GraphSettings(isDirected: false, isWeighted: true))
        for algo in GraphAlgorithmKind.allCases {
            let steps = GraphAlgorithms.run(algo, data: parsed.data, startNodeId: "1", isDirected: false)
            XCTAssertFalse(steps.isEmpty, "Expected non-empty steps for \(algo.rawValue)")
        }
    }

    func testDijkstraBellmanFordAndMST() {
        let parsed = GraphParsers.parse(
            rawText: "1 2 10\n1 3 2\n3 2 3\n2 4 1",
            settings: GraphSettings(isDirected: true, isWeighted: true)
        )
        let dij = GraphAlgorithms.runDijkstra(parsed.data, start: "1", isDirected: true)
        XCTAssertEqual(dij.last?.nodeAnnotations["4"], "d:6")

        let negCycle = GraphParsers.parse(
            rawText: "1 2 1\n2 3 -3\n3 1 1",
            settings: GraphSettings(isDirected: true, isWeighted: true)
        )
        let bf = GraphAlgorithms.runBellmanFord(negCycle.data, start: "1", isDirected: true)
        XCTAssertTrue(bf.last?.title.contains("Negative Cycle") ?? false)

        let kruskal = GraphAlgorithms.runKruskalMST(parsed.data)
        XCTAssertTrue(kruskal.last?.title.contains("6") ?? false)
    }

    func testTarjanSCCAndToposort() {
        let directed = GraphParsers.parse(
            rawText: "1 2\n2 3\n3 1\n3 4",
            settings: GraphSettings(isDirected: true)
        )
        let sccSteps = GraphAlgorithms.runTarjanSCC(directed.data)
        XCTAssertGreaterThanOrEqual(sccSteps.count, 2)
        let topoSteps = GraphAlgorithms.runTopologicalSort(directed.data)
        XCTAssertTrue(topoSteps.last?.title.contains("Cycle") ?? false)
    }

    func testAllGeneratorsLayoutsAndExporters() {
        for gen in GraphGeneratorKind.allCases {
            let result = GraphGenerators.generate(gen, options: .init(nodeCount: 6, rows: 2, cols: 3, isWeighted: true))
            XCTAssertGreaterThanOrEqual(result.data.nodes.count, 6)
        }
        let sample = GraphGenerators.generate(.randomTree, options: .init(nodeCount: 6))
        for layout in GraphLayoutMode.allCases {
            let laidOut = GraphLayouts.apply(layout, to: sample.data, rootId: "1")
            XCTAssertEqual(laidOut.nodes.count, 6)
        }

        let stats = GraphParsers.computeStats(sample.data, isDirected: false)
        XCTAssertTrue(stats.isTree)
        XCTAssertTrue(stats.isBipartite)
        XCTAssertEqual(stats.componentCount, 1)

        let cpp = GraphExporters.toCppAdjacencyList(sample.data, settings: sample.settings)
        XCTAssertTrue(cpp.contains("vector<vector<"))
        let py = GraphExporters.toPythonAdjacencyList(sample.data, settings: sample.settings)
        XCTAssertTrue(py.contains("defaultdict"))
    }

    func testEulerianDisconnectedRejectionAndSafeIndexingToggle() {
        // Two disjoint triangles: every vertex has even degree, but edges are disconnected -> NO Eulerian trail.
        let disjoint = GraphParsers.parse(
            rawText: "1 2\n2 3\n3 1\n4 5\n5 6\n6 4",
            settings: GraphSettings(isDirected: false)
        )
        let euler = GraphAlgorithms.runEulerianPath(disjoint.data, isDirected: false)
        XCTAssertTrue(euler.last?.title.contains("No Eulerian") ?? false)

        // Toggling an already 0-indexed graph to 0-indexed must NOT create duplicate "0" IDs.
        let zeroGraph = GraphParsers.parse(rawText: "0 1\n1 2", settings: GraphSettings(isZeroIndexed: true))
        let stillZero = GraphParsers.toggleIndexing(zeroGraph.data, toZeroIndexed: true)
        XCTAssertEqual(Set(stillZero.nodes.map(\.id)), Set(["0", "1", "2"]))

        // Store undo/redo, reverseAllEdges, clearGraph, and selection delete
        let store = GraphEditorStore()
        store.tabs = [GraphWorkspaceTab(name: "EulerianTest", inputText: "")]
        store.activeTabIndex = 0
        store.syncFromText("1 2 5\n2 3 7")
        XCTAssertEqual(store.currentTab.data.edges.count, 2)
        store.reverseAllEdges()
        XCTAssertTrue(store.currentTab.settings.isDirected)
        XCTAssertEqual(store.currentTab.data.edges.first?.source, "2")
        XCTAssertEqual(store.currentTab.data.edges.first?.target, "1")
        XCTAssertTrue(store.canUndo)
        store.undo()
        XCTAssertEqual(store.currentTab.data.edges.first?.source, "1")
        XCTAssertTrue(store.canRedo)
        store.redo()
        XCTAssertEqual(store.currentTab.data.edges.first?.source, "2")
        store.selectedNodeIDs = ["3"]
        store.deleteSelection()
        XCTAssertEqual(store.currentTab.data.nodes.count, 2)
        XCTAssertEqual(store.currentTab.data.edges.count, 1)

        // Double-click canvas addNode(at:), addEdge, node weight/type update, batch edge weight & quick BFS trace
        let added = store.addNode(at: CGPoint(x: 120, y: 80))
        XCTAssertEqual(store.currentTab.data.nodes.count, 3)
        XCTAssertEqual(store.selectedNodeIDs, [added.id])
        store.updateNode(id: added.id, label: "Root", weight: .some("42"), colorHex: "#10B981")
        let updatedNode = store.currentTab.data.nodes.first(where: { $0.id == added.id })
        XCTAssertEqual(updatedNode?.label, "Root")
        XCTAssertEqual(updatedNode?.nodeType, .string)
        XCTAssertEqual(updatedNode?.weight, "42")
        XCTAssertEqual(updatedNode?.colorHex, "#10B981")

        let connected = store.addEdge(source: added.id, target: "1")
        XCTAssertNotNil(connected)
        store.selectedEdgeIDs = Set(store.currentTab.data.edges.map(\.id))
        store.batchUpdateSelectedEdgesWeight("9")
        XCTAssertTrue(store.currentTab.data.edges.allSatisfy { $0.weight == "9" })

        store.runQuickAlgorithm(.bfs, startNodeID: added.id)
        XCTAssertEqual(store.selectedAlgorithm, .bfs)
        XCTAssertFalse(store.algorithmSteps.isEmpty)

        // Ctrl/Cmd/Shift multi-select toggle + batch modification for nodes & edges together
        store.clearSelection()
        store.toggleNodeInSelection("1")
        store.toggleNodeInSelection(added.id)
        if let firstEdgeID = store.currentTab.data.edges.first?.id {
            store.toggleEdgeInSelection(firstEdgeID)
            if let secondEdge = connected?.id, secondEdge != firstEdgeID {
                store.toggleEdgeInSelection(secondEdge)
            }
            XCTAssertEqual(store.selectedNodeIDs, Set(["1", added.id]))
            XCTAssertTrue(store.allSelectedEdgeIDs.contains(firstEdgeID))

            store.recolorSelectedNodes("#F43F5E")
            store.batchUpdateSelectedNodesWeight("99")
            store.batchRecolorSelectedEdges("#10B981")
            store.batchUpdateSelectedEdgesStyle(.dashed)
            if store.currentTab.data.edges.first(where: { $0.id == firstEdgeID })?.directed == true {
                let origSrc = store.currentTab.data.edges.first(where: { $0.id == firstEdgeID })!.source
                let origDst = store.currentTab.data.edges.first(where: { $0.id == firstEdgeID })!.target
                store.batchReverseSelectedEdges()
                let flipped = store.currentTab.data.edges.first(where: { $0.id == firstEdgeID })!
                XCTAssertEqual(flipped.source, origDst)
                XCTAssertEqual(flipped.target, origSrc)
            }
            XCTAssertEqual(store.currentTab.data.nodes.first(where: { $0.id == "1" })?.colorHex, "#F43F5E")
            XCTAssertEqual(store.currentTab.data.nodes.first(where: { $0.id == added.id })?.weight, "99")
            XCTAssertEqual(store.currentTab.data.edges.first(where: { $0.id == firstEdgeID })?.colorHex, "#10B981")
            XCTAssertEqual(store.currentTab.data.edges.first(where: { $0.id == firstEdgeID })?.style, .dashed)

            store.toggleEdgeInSelection(firstEdgeID)
            XCTAssertFalse(store.allSelectedEdgeIDs.contains(firstEdgeID))
        }
        store.toggleNodeInSelection("1")
        XCTAssertEqual(store.selectedNodeIDs, Set([added.id]))
    }

    func testAllLayoutsAndStoreTabsAndIndexingStability() {
        let store = GraphEditorStore()
        store.tabs = [GraphWorkspaceTab(name: "Audit", inputText: "", settings: GraphSettings(isDirected: false, isWeighted: false, isZeroIndexed: false))]
        store.activeTabIndex = 0
        store.syncFromText("1 2\n2 3\n3 4\n4 1\n1 3")
        store.setTreeRoot(nodeID: "2")
        XCTAssertEqual(store.currentTab.settings.treeRootId, "2")

        // All GraphLayoutMode variants produce finite coordinates
        for mode in GraphLayoutMode.allCases {
            store.applyLayout(mode)
            for node in store.currentTab.data.nodes {
                XCTAssertTrue(node.x.isFinite && node.y.isFinite)
            }
        }

        // Switching 1-based -> 0-based -> 1-based remaps treeRootId safely and clears stale selection
        store.selectedNodeIDs = ["2"]
        store.toggleIndexing(toZeroIndexed: true)
        XCTAssertTrue(store.currentTab.settings.isZeroIndexed)
        XCTAssertEqual(store.currentTab.settings.treeRootId, "1")
        XCTAssertTrue(store.selectedNodeIDs.isEmpty)
        store.toggleIndexing(toZeroIndexed: false)
        XCTAssertFalse(store.currentTab.settings.isZeroIndexed)
        XCTAssertEqual(store.currentTab.settings.treeRootId, "2")

        // Custom node count adds isolated nodes cleanly
        store.setCustomNodeCount(6)
        XCTAssertEqual(store.currentTab.data.nodes.count, 6)

        // Algorithm run + clearAlgorithm guard
        store.runQuickAlgorithm(.dfs, startNodeID: "1")
        XCTAssertFalse(store.algorithmSteps.isEmpty)
    }
}
