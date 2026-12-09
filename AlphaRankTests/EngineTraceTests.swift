import XCTest
@testable import AlphaRank
final class EngineTraceTests: XCTestCase {
    private struct Trace: Decodable {
        let name: String
        let snapshot: Snapshot
        let steps: [Step]
        let result: Done
    }
    private struct Step: Decodable {
        let ask: Ask
        let winnerId: ID?
    }
    func testReferenceTracesMatchEveryField() throws {
        let file = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "engine-traces", withExtension: "json"))
        let traces = try JSONDecoder().decode([Trace].self, from: Data(contentsOf: file))
        for trace in traces {
            var snap = trace.snapshot
            for step in trace.steps {
                XCTAssertEqual(plan(snap), .ask(step.ask), trace.name)
                snap.duels.append(Duel(aId: step.ask.aId, bId: step.ask.bId, winnerId: step.winnerId, decisionMs: 100, mode: .classic, kind: step.ask.kind, round: step.ask.round))
            }
            XCTAssertEqual(plan(snap), .done(trace.result), trace.name)
        }
    }
}
