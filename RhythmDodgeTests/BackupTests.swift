import XCTest
@testable import RhythmDodge

@MainActor
final class BackupTests: XCTestCase {
    private func withDefaults(_ body: (UserDefaults, UserDefaults) throws -> Void) throws {
        let names = (0..<2).map { _ in "backup-\(UUID().uuidString)" }
        let stores = try names.map { try XCTUnwrap(UserDefaults(suiteName: $0)) }
        defer {
            for (name, store) in zip(names, stores) {
                store.removePersistentDomain(forName: name)
            }
        }
        try body(stores[0], stores[1])
    }

    private func makeFlow(_ defaults: UserDefaults) -> AppFlow {
        AppFlow(
            store: HighScoreStore(defaults: defaults),
            streaks: DailyStreakStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults),
            selectionStore: SelectionStore(defaults: defaults)
        )
    }

    private func play(_ flow: AppFlow, _ song: Song) {
        flow.select(song)
        flow.start(autoPlays: true)
        if case .playing(let session) = flow.screen {
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
        }
        flow.finish(cleared: true)
        flow.showSelection()
    }

    func testRecordsMoveToAnotherPhone() throws {
        try withDefaults { old, new in
            let song = Song.library[1]
            let first = makeFlow(old)
            first.settings.noteSpeed = .fast
            first.save(rival: 4321, for: song, difficulty: first.difficulty)
            play(first, song)
            let best = first.best(for: song)
            XCTAssertGreaterThan(best, 0)

            let other = makeFlow(new)
            play(other, Song.library[3])
            XCTAssertGreaterThan(other.best(for: Song.library[3]), 0)

            let data = try XCTUnwrap(Backup(defaults: old).data)
            let backup = try XCTUnwrap(Backup(data: data))
            XCTAssertEqual(backup.stats, first.stats)
            XCTAssertTrue(backup.summary.contains("1판"))
            backup.restore(to: new)

            let moved = makeFlow(new)
            XCTAssertEqual(moved.best(for: song), best)
            XCTAssertEqual(moved.best(for: Song.library[3]), 0)
            XCTAssertEqual(moved.stats, first.stats)
            XCTAssertEqual(moved.settings, first.settings)
            XCTAssertEqual(moved.song, song)
            XCTAssertEqual(moved.rival(for: song, difficulty: moved.difficulty), 4321)
        }
    }

    func testOnlyRecordsOfThisGameAreMoved() throws {
        try withDefaults { old, new in
            old.set("비밀", forKey: "someone-else")
            old.set(7, forKey: "best-score.first-light.easy")
            new.set("그대로", forKey: "someone-else")
            let data = try XCTUnwrap(Backup(defaults: old).data)
            try XCTUnwrap(Backup(data: data)).restore(to: new)
            XCTAssertEqual(new.string(forKey: "someone-else"), "그대로")
            XCTAssertEqual(new.integer(forKey: "best-score.first-light.easy"), 7)
        }
    }

    func testOtherFilesAreRefused() throws {
        XCTAssertNil(Backup(data: Data()))
        XCTAssertNil(Backup(data: Data("안녕".utf8)))
        let plist = try PropertyListSerialization.data(
            fromPropertyList: ["rhythm-dodge-backup": 99, "records": [String: Int]()] as [String: Any],
            format: .binary,
            options: 0
        )
        XCTAssertNil(Backup(data: plist))
    }
}
