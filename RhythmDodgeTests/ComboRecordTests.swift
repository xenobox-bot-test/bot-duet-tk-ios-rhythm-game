import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class ComboRecordTests: XCTestCase {
    private func scene(bestCombo: Int?) -> GameScene {
        let notes = (0..<52).map { Note(id: $0, kind: .beat, lane: .center, time: 1 + Double($0) * 0.25) }
        let chart = Chart(notes: notes, approachTime: 1, duration: 20)
        let session = GameSession(chart: chart, autoPlays: true, bestCombo: bestCombo)
        let scene = GameScene(session: session, size: CGSize(width: 300, height: 600))
        scene.update(100)
        return scene
    }

    private func hit(_ scene: GameScene, _ range: Range<Int>) {
        for index in range {
            scene.update(101.01 + Double(index) * 0.25)
        }
    }

    func testARecordIsCheeredOnlyOnce() {
        var record = ComboRecord(best: 30)
        XCTAssertFalse(record.breaks(at: 30))
        XCTAssertTrue(record.breaks(at: 31))
        XCTAssertFalse(record.breaks(at: 32))
        XCTAssertFalse(record.breaks(at: 0))
        XCTAssertFalse(record.breaks(at: 31))
    }

    func testAShortRecordOrNoneIsNotCheered() {
        for best in [nil, 0, ScoreBoard.notableCombo - 1] {
            var record = ComboRecord(best: best)
            XCTAssertFalse(record.breaks(at: 200))
        }
    }

    func testPassingTheRecordShowsABannerThatFits() throws {
        let scene = self.scene(bestCombo: 30)
        hit(scene, 0..<30)
        XCTAssertNil(scene.shownComboRecord)
        hit(scene, 30..<31)
        XCTAssertEqual(scene.shownComboRecord, ComboRecord.text)
        XCTAssertLessThanOrEqual(try XCTUnwrap(scene.bannerWidths.max()), scene.size.width * 0.91)
    }

    func testTheRecordTakesThePlaceOfTheFiftyComboBanner() {
        let record = scene(bestCombo: 49)
        let usual = scene(bestCombo: nil)
        for scene in [record, usual] {
            hit(scene, 0..<50)
        }
        XCTAssertEqual(record.shownComboRecord, ComboRecord.text)
        XCTAssertNil(record.shownMilestone)
        XCTAssertNil(usual.shownComboRecord)
        XCTAssertEqual(usual.shownMilestone, "50 콤보!")
    }

    func testTheResultNamesANewRecord() {
        var board = ScoreBoard()
        (0..<31).forEach { _ in board.record(.perfect) }
        board.record(.miss)
        var result = GameResult(song: Song.library[0], difficulty: .easy, cleared: false, board: board)
        XCTAssertFalse(result.breaksComboRecord)
        for (previous, isRecord) in [(0, false), (30, true), (31, false)] {
            result.previousCombo = previous
            XCTAssertEqual(result.breaksComboRecord, isRecord, "\(previous)")
            XCTAssertEqual(result.summaryText.hasSuffix("최대 31콤보 신기록!"), isRecord, result.summaryText)
        }
        result.previousCombo = 30
        XCTAssertTrue(result.deservesCelebration)
        result.isUnranked = true
        XCTAssertFalse(result.breaksComboRecord)
        XCTAssertFalse(result.deservesCelebration)
    }

    func testTheResultKeepsTheRecordFromBeforeThePlay() throws {
        let name = "combo-result-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        var board = ScoreBoard()
        (0..<25).forEach { _ in board.record(.perfect) }
        var stats = PlayerStats()
        stats.add(GameResult(song: Song.library[0], difficulty: .easy, cleared: false, board: board), seconds: 10)
        let store = PlayerStatsStore(defaults: defaults)
        store.save(stats)
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: store,
            missionStore: DailyMissionStore(defaults: defaults)
        )
        flow.start()
        flow.finish(cleared: false)
        guard case .result(let result) = flow.screen else {
            return XCTFail("\(flow.screen)")
        }
        XCTAssertEqual(result.previousCombo, 25)
        XCTAssertFalse(result.breaksComboRecord)
    }

    func testOnlyMyOwnRankedPlaysChaseTheRecord() throws {
        let name = "combo-record-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        var board = ScoreBoard()
        (0..<35).forEach { _ in board.record(.perfect) }
        var stats = PlayerStats()
        stats.add(GameResult(song: Song.library[0], difficulty: .easy, cleared: false, board: board), seconds: 10)
        let store = PlayerStatsStore(defaults: defaults)
        store.save(stats)
        let flow = AppFlow(settingsStore: SettingsStore(defaults: defaults), statsStore: store)
        for (neverFails, expected) in [(false, 35), (true, nil)] as [(Bool, Int?)] {
            flow.settings.neverFails = neverFails
            flow.start()
            guard case .playing(let session) = flow.screen else {
                return XCTFail("The song did not start")
            }
            XCTAssertEqual(session.bestCombo, expected)
            flow.showSelection()
        }
    }
}
