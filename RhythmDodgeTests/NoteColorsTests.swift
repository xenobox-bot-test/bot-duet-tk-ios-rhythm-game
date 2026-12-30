import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class NoteColorsTests: XCTestCase {
    private func assertSame(_ color: SKColor?, _ tone: NoteColors.Tone, line: UInt = #line) throws {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        let color = try XCTUnwrap(color, line: line)
        let isReadable = color.getRed(&red, green: &green, blue: &blue, alpha: nil)
        XCTAssertTrue(isReadable, line: line)
        XCTAssertEqual(Double(red), tone.red, accuracy: 0.01, line: line)
        XCTAssertEqual(Double(green), tone.green, accuracy: 0.01, line: line)
        XCTAssertEqual(Double(blue), tone.blue, accuracy: 0.01, line: line)
    }

    func testEveryKindIsEasyToTellApart() {
        for colors in NoteColors.allCases {
            XCTAssertGreaterThan(colors.beat.distance(to: colors.obstacle), 0.6, colors.rawValue)
            XCTAssertGreaterThan(colors.beat.distance(to: colors.shield), 0.6, colors.rawValue)
            XCTAssertGreaterThan(colors.obstacle.distance(to: colors.shield), 0.6, colors.rawValue)
        }
    }

    func testNotesAreDrawnInTheChosenColors() throws {
        let chart = Chart(
            notes: [
                Note(id: 0, kind: .beat, lane: .left, time: 1),
                Note(id: 1, kind: .shield, lane: .center, time: 1),
                Note(id: 2, kind: .obstacle, lane: .right, time: 1)
            ],
            approachTime: 1,
            duration: 3
        )
        for colors in NoteColors.allCases {
            let scene = GameScene(
                session: GameSession(chart: chart),
                size: CGSize(width: 390, height: 844),
                noteColors: colors
            )
            scene.update(100)
            scene.update(100.5)
            try assertSame(scene.strokeColor(ofNote: 0), colors.beat)
            try assertSame(scene.strokeColor(ofNote: 1), colors.shield)
            try assertSame(scene.strokeColor(ofNote: 2), colors.obstacle)
        }
    }

    func testOffbeatNotesGetTheirOwnColorWhenChosen() throws {
        let chart = Chart(
            notes: [
                Note(id: 0, kind: .beat, lane: .left, time: 1),
                Note(id: 1, kind: .beat, lane: .center, time: 1.25),
                Note(id: 2, kind: .shield, lane: .right, time: 1.25)
            ],
            approachTime: 1,
            duration: 3
        )
        XCTAssertEqual(chart.notes.map { chart.isOffbeat($0) }, [false, true, true])
        for colors in NoteColors.allCases {
            for tints in [false, true] {
                let scene = GameScene(
                    session: GameSession(chart: chart),
                    size: CGSize(width: 390, height: 844),
                    noteColors: colors,
                    tintsOffbeats: tints
                )
                scene.update(100)
                scene.update(100.5)
                try assertSame(scene.strokeColor(ofNote: 0), colors.beat)
                try assertSame(scene.strokeColor(ofNote: 1), tints ? colors.offbeat : colors.beat)
                try assertSame(scene.strokeColor(ofNote: 2), colors.shield)
            }
            for other in [colors.beat, colors.obstacle, colors.shield, colors.heart, colors.bolt] {
                XCTAssertGreaterThan(colors.offbeat.distance(to: other), 0.6, colors.rawValue)
            }
        }
    }

    func testSongsKeepTheirBeatsAtEverySpeed() throws {
        for song in Song.library {
            let chart = Chart(song: song, difficulty: .hard)
            let offbeats = chart.notes.filter { $0.kind.isHittable && chart.isOffbeat($0) }.map(\.id)
            XCTAssertFalse(offbeats.isEmpty, song.id)
            XCTAssertLessThan(offbeats.count, chart.notes.count / 2, song.id)
            let slow = chart.played(at: 0.75)
            XCTAssertEqual(slow.notes.filter { $0.kind.isHittable && slow.isOffbeat($0) }.map(\.id), offbeats, song.id)
        }
    }

    func testTheColorsAreSavedAndUnknownOnesFallBack() throws {
        var settings = GameSettings()
        settings.noteColors = .blueOrange
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
        let unknown = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"noteColors":"rainbow"}"#.utf8))
        XCTAssertEqual(unknown.noteColors, .standard)
    }
}
