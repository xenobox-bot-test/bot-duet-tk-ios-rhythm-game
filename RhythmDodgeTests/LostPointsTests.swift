import XCTest
@testable import RhythmDodge

final class LostPointsTests: XCTestCase {
    private func judgements(_ text: String) -> [Judgement] {
        text.map { letter in
            switch letter {
            case "p": .perfect
            case "g": .good
            default: .miss
            }
        }
    }

    private func board(_ text: String) -> ScoreBoard {
        var board = ScoreBoard()
        for judgement in judgements(text) {
            board.record(judgement, offset: judgement == .miss ? nil : 0)
        }
        return board
    }

    func testAPerfectPlayLosesNothing() {
        let lost = board("pppppppppppppppppppppppppppppp").lostPoints
        XCTAssertEqual(lost.total, 0)
        XCTAssertTrue(lost.losses.isEmpty)
        XCTAssertEqual(lost.share(of: .combo), 0)
    }

    func testAGoodLosesTheDifference() {
        let lost = board("g").lostPoints
        XCTAssertEqual(lost.points[.good], 400)
        XCTAssertEqual(lost.total, 400)
    }

    func testAMissLosesTheNoteAndTheCombo() {
        let lost = board("ppppppppppmpppppppppp").lostPoints
        XCTAssertEqual(lost.points[.miss], 2000)
        XCTAssertEqual(lost.points[.combo], 11_000)
        XCTAssertEqual(lost.losses.map(\.cause), [.combo, .miss])
        XCTAssertEqual(lost.share(of: .combo), 11.0 / 13, accuracy: 0.001)
    }

    func testWhatWasLostAndEarnedMakesAPerfectScore() {
        var rules = GameRules()
        rules.savesFever = true
        var played = ScoreBoard(rules: rules)
        var perfect = ScoreBoard(rules: rules)
        for judgement in judgements("ppppppppppppgmpppppppppggmppppppppppppppp") {
            played.record(judgement, offset: 0)
            perfect.record(.perfect, offset: 0)
        }
        XCTAssertEqual(played.score + played.lostPoints.total, perfect.score)
    }
}
