import XCTest
@testable import RhythmDodge

@MainActor
final class FinaleTests: XCTestCase {
    private let notes = [
        Note(id: 0, kind: .beat, lane: .left, time: 1.2),
        Note(id: 1, kind: .beat, lane: .right, time: 1.6),
        Note(id: 2, kind: .obstacle, lane: .center, time: 1.9)
    ]

    private func scene(intro: Bool = true, startTime: TimeInterval = 0) -> GameScene {
        let session = GameSession(
            chart: Chart(notes: notes, approachTime: 1, duration: 4),
            intro: intro ? GameSession.Intro(title: "곡", detail: "보통") : nil,
            startTime: startTime
        )
        return GameScene(session: session, size: CGSize(width: 390, height: 844), reducesMotion: false)
    }

    func testOnlyTheLastNoteOfASongIsSpecial() {
        let song = scene()
        song.update(100)
        song.update(101)
        XCTAssertEqual(song.visibleNoteIDs, [0, 1, 2])
        XCTAssertFalse(song.isFinale(note: 0))
        XCTAssertTrue(song.isFinale(note: 1))
        XCTAssertFalse(song.isFinale(note: 2))
        let practice = scene(intro: false)
        practice.update(100)
        practice.update(101)
        XCTAssertFalse(practice.isFinale(note: 1))
        let section = scene(startTime: 0.5)
        section.update(100)
        section.update(100.5)
        XCTAssertFalse(section.isFinale(note: 1))
    }

    func testPractisingAPartHasNoGoldenNote() throws {
        let name = "finale-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(settingsStore: SettingsStore(defaults: defaults))
        flow.start()
        guard case .playing(let song) = flow.screen else {
            return XCTFail("expected a song")
        }
        XCTAssertEqual(song.intro?.hasFinale, true)
        flow.practice(PracticePart.parts(of: flow.song, .easy)[0].only)
        guard case .playing(let part) = flow.screen else {
            return XCTFail("expected a part")
        }
        XCTAssertEqual(part.intro?.hasFinale, false)
    }

    func testHittingTheLastNoteIsCheered() {
        let song = scene()
        song.update(100)
        song.update(101.2)
        song.tap(.left, at: 101.2)
        XCTAssertNil(song.shownFinale)
        song.update(101.6)
        song.tap(.right, at: 101.6)
        XCTAssertEqual(song.shownFinale, "끝까지 완벽해요!")
        XCTAssertEqual(song.fireworks, Firework.finale(isPerfect: true, isHoliday: false).count)
    }

    func testAMistakeChangesTheWords() {
        let song = scene()
        song.update(100)
        song.update(101.6)
        song.tap(.right, at: 101.6)
        XCTAssertEqual(song.shownFinale, "마지막 노트까지 쳤어요!")
        XCTAssertLessThan(song.fireworks, Firework.finale(isPerfect: true, isHoliday: false).count)
        XCTAssertGreaterThan(song.fireworks, 0)
        XCTAssertLessThanOrEqual(song.bannerWidths.max() ?? 0, song.size.width * 0.91)
    }

    func testMissingTheLastNoteIsNotCheered() {
        let song = scene()
        song.update(100)
        song.update(101.2)
        song.tap(.left, at: 101.2)
        song.update(102.5)
        XCTAssertNil(song.shownFinale)
        XCTAssertEqual(song.fireworks, 0)
    }
}
