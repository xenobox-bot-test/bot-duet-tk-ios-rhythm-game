import XCTest
@testable import RhythmDodge

private struct NotPlaying: Error {}

@MainActor
final class GameShortcutTests: XCTestCase {
    private func withFlow(_ body: (AppFlow) throws -> Void) throws {
        let name = "game-shortcut-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(AppFlow(store: HighScoreStore(defaults: defaults), settingsStore: SettingsStore(defaults: defaults)))
    }

    private func session(in flow: AppFlow) throws -> GameSession {
        guard case .playing(let session) = flow.screen else {
            throw NotPlaying()
        }
        return session
    }

    func testARequestIsTakenOnlyOnce() {
        let inbox = ShortcutInbox()
        XCTAssertNil(inbox.take())
        inbox.ask(for: .daily)
        inbox.ask(for: .endless)
        XCTAssertEqual(inbox.take(), .endless)
        XCTAssertNil(inbox.take())
    }

    func testEachShortcutStartsItsOwnGame() throws {
        try withFlow { flow in
            flow.select(Song.library[2])
            flow.open(.lastSong)
            XCTAssertEqual(try session(in: flow).intro?.title, Song.library[2].title)
            flow.open(.endless)
            XCTAssertTrue(try session(in: flow).isEndless)
            flow.open(.daily)
            XCTAssertEqual(try session(in: flow).intro?.title, "오늘의 도전")
            let day = Date(timeIntervalSince1970: 1_798_000_000)
            flow.open(.pick, on: day)
            XCTAssertEqual(try session(in: flow).intro?.title, DailyPick(date: day).song.title)
            flow.open(.timeCourse(minutes: 3))
            XCTAssertTrue(try session(in: flow).intro?.detail.contains("3분 코스 1/") == true)
        }
    }

    func testTheHomeScreenActionsAskForTheirGame() {
        let inbox = ShortcutInbox()
        XCTAssertFalse(QuickAction.ask(for: "gone", in: inbox))
        XCTAssertNil(inbox.take())
        for action in QuickAction.allCases {
            XCTAssertEqual(action.item.type, action.rawValue)
            XCTAssertEqual(action.item.localizedTitle, action.title)
            XCTAssertTrue(QuickAction.ask(for: action.item.type, in: inbox))
            XCTAssertEqual(inbox.take(), action.shortcut)
        }
        XCTAssertLessThanOrEqual(QuickAction.allCases.count, 4)
    }

    func testThePhrasesCoverEveryShortcut() {
        XCTAssertEqual(GameShortcuts.appShortcuts.count, 5)
        XCTAssertEqual(CourseTime.caseDisplayRepresentations.keys.map(\.rawValue).sorted(), TimeCourse.choices)
    }
}
