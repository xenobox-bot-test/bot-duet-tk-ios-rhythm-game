import XCTest
@testable import RhythmDodge

@MainActor
final class GameRulesTests: XCTestCase {
    func testPlainRulesChangeNothing() {
        XCTAssertEqual(DailyRule.plain.rules, GameRules())
        XCTAssertNil(DailyRule.plain.title)
        XCTAssertEqual(GameRules().noteOpacity(at: 0.9), 1)
        for rule in DailyRule.allCases where rule != .plain {
            XCTAssertNotEqual(rule.rules, GameRules(), rule.rawValue)
            XCTAssertNotNil(rule.title)
            XCTAssertNotNil(rule.detail)
        }
    }

    func testSpikesHurtTwiceAsMuch() {
        var plain = ScoreBoard()
        plain.recordObstacleHit()
        XCTAssertEqual(plain.health, 80)
        var spikes = ScoreBoard(rules: DailyRule.spikes.rules)
        spikes.recordObstacleHit()
        XCTAssertEqual(spikes.health, 60)
    }

    func testRushFillsTheFeverTwiceAsFast() {
        var board = ScoreBoard(rules: DailyRule.rush.rules)
        (0..<9).forEach { _ in board.record(.perfect) }
        XCTAssertEqual(board.fevers, 0)
        board.record(.perfect)
        XCTAssertEqual(board.fevers, 1)
    }

    func testHiddenNotesFadeButObstaclesStay() throws {
        let notes = [
            Note(id: 0, kind: .beat, lane: .left, time: 2),
            Note(id: 1, kind: .obstacle, lane: .right, time: 2)
        ]
        let session = GameSession(
            chart: Chart(notes: notes, approachTime: 1, duration: 4),
            rules: DailyRule.hidden.rules
        )
        let scene = GameScene(session: session, size: CGSize(width: 300, height: 600))
        scene.update(100)
        scene.update(101.2)
        XCTAssertEqual(try XCTUnwrap(scene.opacity(ofNote: 0)), 1, accuracy: 0.001)
        scene.update(101.6)
        let fading = try XCTUnwrap(scene.opacity(ofNote: 0))
        XCTAssertGreaterThan(fading, 0)
        XCTAssertLessThan(fading, 1)
        scene.update(101.8)
        XCTAssertEqual(try XCTUnwrap(scene.opacity(ofNote: 0)), 0, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(scene.opacity(ofNote: 1)), 1, accuracy: 0.001)
    }

    func testEveryRuleComesUpAndTheDailyGameUsesIt() throws {
        let calendar = DailyChallenge.calendar
        let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 12)))
        var days: [DailyRule: Date] = [:]
        for offset in 0..<60 {
            let day = try XCTUnwrap(calendar.date(byAdding: .day, value: offset, to: start))
            days[DailyChallenge(date: day).rule] = day
        }
        XCTAssertEqual(Set(days.keys), Set(DailyRule.allCases))
        let flow = AppFlow()
        for (rule, day) in days {
            flow.startDaily(on: day)
            guard case .playing(let session) = flow.screen else {
                return XCTFail("expected a game")
            }
            XCTAssertEqual(session.rules, rule.rules)
            if let detail = rule.detail {
                XCTAssertEqual(session.intro?.detail, detail)
            }
        }
        flow.start()
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        XCTAssertEqual(session.rules, GameRules())
        flow.showSelection()
    }
}
