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
}
