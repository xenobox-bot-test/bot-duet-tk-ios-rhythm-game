import XCTest
@testable import RhythmDodge

@MainActor
final class FriendTargetTests: XCTestCase {
    func testOnlyRealScoresAreAccepted() {
        XCTAssertEqual(FriendTarget(text: "12,300점")?.score, 12_300)
        XCTAssertEqual(FriendTarget(text: "0070")?.score, 70)
        for text in ["", "점수", "0", "123456789"] {
            XCTAssertNil(FriendTarget(text: text), text)
        }
    }

    func testTheTextsFollowTheGap() {
        let target = FriendTarget(score: 5000)
        XCTAssertEqual(target.chaseText(for: 1000), "친구까지 \(4000.formatted())")
        XCTAssertEqual(target.chaseText(for: 5000), "친구까지 0")
        XCTAssertEqual(target.chaseText(for: 5001), "친구를 앞섰어요!")
        XCTAssertEqual(target.resultText(for: 6200), "친구보다 \(1200.formatted())점 높아요!")
        XCTAssertEqual(target.resultText(for: 5000), "친구와 점수가 같아요")
        XCTAssertEqual(target.resultText(for: 4000), "친구를 이기려면 \(1000.formatted())점이 더 필요해요")
    }

    func testTheTargetStaysForARetryButNotForOtherSongsOrPractice() throws {
        let name = "friend-target-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        let song = try XCTUnwrap(WordSong.song(for: "바다"))
        flow.startWordSong(song, target: FriendTarget(score: 900))
        flow.finish(cleared: false)
        guard case .result(let result) = flow.screen else {
            return XCTFail("\(flow.screen)")
        }
        XCTAssertEqual(result.target, FriendTarget(score: 900))
        flow.restart()
        XCTAssertEqual(target(in: flow), FriendTarget(score: 900))
        flow.start()
        XCTAssertNil(target(in: flow))
        flow.settings.neverFails = true
        flow.startWordSong(song, target: FriendTarget(score: 900))
        XCTAssertNil(target(in: flow))
        flow.showSelection()
    }

    private func target(in flow: AppFlow) -> FriendTarget? {
        guard case .playing(let session) = flow.screen else {
            return nil
        }
        return session.target
    }
}
