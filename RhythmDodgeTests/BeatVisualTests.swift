import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class BeatVisualTests: XCTestCase {
    private func makeScene(_ notes: [Note], reducesMotion: Bool = false) -> GameScene {
        let chart = Chart(notes: notes, approachTime: 1, duration: 30, beatDuration: 0.5)
        return GameScene(
            session: GameSession(chart: chart),
            size: CGSize(width: 300, height: 600),
            reducesMotion: reducesMotion
        )
    }

    func testPulseIsStrongestOnTheBeatAndFades() {
        let pulse = BeatPulse(beatDuration: 0.5)
        XCTAssertEqual(pulse.strength(at: 0), 1)
        XCTAssertEqual(pulse.strength(at: 1.5), 1, accuracy: 0.0001)
        XCTAssertEqual(pulse.strength(at: 0.25), 0.125, accuracy: 0.0001)
        XCTAssertLessThan(pulse.strength(at: 0.49), 0.01)
        XCTAssertEqual(pulse.strength(at: -1), 0)
        XCTAssertEqual(BeatPulse(beatDuration: 0).strength(at: 1), 0)
    }

    func testChartKeepsTheSongTempo() {
        for song in Song.library {
            XCTAssertEqual(Chart(song: song, difficulty: .normal).beatDuration, song.beatDuration, song.id)
        }
    }

    func testEverySongHasItsOwnColor() {
        let hues = Song.library.map(\.hue).sorted()
        for (lower, higher) in zip(hues, hues.dropFirst()) {
            XCTAssertGreaterThan(higher - lower, 0.05)
        }
        let colors = hues.map { hue in
            let chart = Chart(notes: [], approachTime: 1, duration: 5)
            let scene = GameScene(
                session: GameSession(chart: chart, hue: hue),
                size: CGSize(width: 300, height: 600)
            )
            return [scene.glowColor, scene.backgroundColor]
        }
        XCTAssertEqual(Set(colors).count, Song.library.count)
    }

    func testFlowPassesTheSongColorToTheGame() {
        let flow = AppFlow()
        flow.select(Song.library[2])
        flow.start()
        guard case .playing(let session) = flow.screen else {
            return XCTFail("expected a game")
        }
        XCTAssertEqual(session.hue, Song.library[2].hue)
        flow.showSelection()
    }

    func testDailyColorIsTheSameAllDay() {
        let first = DailyChallenge(date: Date(timeIntervalSinceReferenceDate: 0))
        let second = DailyChallenge(date: Date(timeIntervalSinceReferenceDate: 60))
        XCTAssertEqual(first.song.hue, second.song.hue)
        XCTAssertTrue((0..<1).contains(first.song.hue))
    }

    func testBackgroundBrightensOnTheBeat() {
        let scene = makeScene([])
        scene.update(100)
        scene.update(101)
        let onBeat = scene.glowStrength
        scene.update(101.4)
        XCTAssertGreaterThan(onBeat, scene.glowStrength * 1.5)
    }

    func testReducedMotionKeepsTheBackgroundSteady() {
        let scene = makeScene([], reducesMotion: true)
        scene.update(100)
        scene.update(101)
        let onBeat = scene.glowStrength
        scene.update(101.4)
        XCTAssertEqual(onBeat, scene.glowStrength, accuracy: 0.0001)
    }

    func testTenHitsChangeTheColorAndAMissResetsIt() {
        let notes = (0..<10).map { Note(id: $0, kind: .beat, lane: .left, time: Double($0) * 0.5 + 1) }
            + [Note(id: 10, kind: .beat, lane: .left, time: 8)]
        let scene = makeScene(notes)
        scene.update(100)
        let base = scene.glowColor
        for index in 0..<10 {
            scene.tap(.left, at: 101 + Double(index) * 0.5)
        }
        scene.update(105.6)
        XCTAssertNotEqual(scene.glowColor, base)
        XCTAssertNotNil(scene.childNode(withName: "//tier"))
        scene.update(108.5)
        XCTAssertEqual(scene.glowColor, base)
    }
}
