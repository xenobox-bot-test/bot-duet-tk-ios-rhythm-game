import XCTest
@testable import RhythmDodge

@MainActor
final class UsualAccuracyTests: XCTestCase {
    private func result(perfects: Int, misses: Int, usual: Double? = nil) -> GameResult {
        var board = ScoreBoard()
        (0..<perfects).forEach { _ in board.record(.perfect, offset: 0) }
        (0..<misses).forEach { _ in board.record(.miss) }
        var result = GameResult(song: Song.library[0], difficulty: .normal, cleared: true, board: board)
        result.usualAccuracy = usual
        return result
    }

    func testTheAverageNeedsFiveGamesAndUsesTheLatest() {
        var stats = PlayerStats()
        stats.add(result(perfects: 0, misses: 1), seconds: 1)
        (0..<4).forEach { _ in stats.add(result(perfects: 1, misses: 0), seconds: 1) }
        XCTAssertEqual(stats.usualAccuracy ?? 0, 0.8, accuracy: 0.0001)
        stats.add(result(perfects: 1, misses: 0), seconds: 1)
        XCTAssertEqual(stats.usualAccuracy ?? 0, 1, accuracy: 0.0001)
        XCTAssertNil(PlayerStats().usualAccuracy)
    }

    func testOneLineSumsUpTheGame() {
        let played = result(perfects: 3, misses: 1)
        let accuracy = 0.75.formatted(.percent.precision(.fractionLength(1)))
        XCTAssertEqual(played.summaryText, "정확도 \(accuracy) · 최대 3콤보")
        XCTAssertEqual(played.cardDetail, "보통 · \(played.summaryText)")
    }

    func testTheTextSaysHowFarFromTheAverage() {
        XCTAssertNil(result(perfects: 1, misses: 0).accuracyChangeText)
        XCTAssertEqual(result(perfects: 1, misses: 0, usual: 0.9).accuracyChangeText, "정확도가 최근 5판 평균보다 10%p 높아요")
        XCTAssertEqual(result(perfects: 1, misses: 1, usual: 0.75).accuracyChangeText, "정확도가 최근 5판 평균보다 25%p 낮아요")
        XCTAssertEqual(result(perfects: 1, misses: 1, usual: 0.501).accuracyChangeText, "정확도가 최근 5판 평균과 같아요")
    }

    func testTheGameItselfIsNotPartOfItsAverage() throws {
        let name = "usual-accuracy-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
        var known: [Bool] = []
        for _ in 0..<6 {
            flow.start()
            flow.finish(cleared: false)
            guard case .result(let result) = flow.screen else {
                return XCTFail("\(flow.screen)")
            }
            known.append(result.usualAccuracy != nil)
        }
        XCTAssertEqual(known, [false, false, false, false, false, true])
    }
}
