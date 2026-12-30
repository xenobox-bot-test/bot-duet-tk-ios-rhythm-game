import XCTest
@testable import RhythmDodge

@MainActor
final class PlayerTitleTests: XCTestCase {
    private let level = PlayerLevel(experience: PlayerLevel.threshold(of: 5))

    func testLevelTitlesAndAchievementsCanBeChosen() {
        var title = PlayerTitle(level: level, achievements: [.combo, .endless])
        XCTAssertEqual(title.choices, ["새내기", "리듬 여행자", "끊기지 않는 흐름", "버티기 시작"])
        XCTAssertEqual(title.name, "리듬 여행자")
        title.chosen = "버티기 시작"
        XCTAssertEqual(title.text, "레벨 5 · 버티기 시작")
        XCTAssertEqual(title.spokenText, "레벨 5 · 버티기 시작, 다음 레벨까지 경험치 500")
        title.chosen = "리듬 달인"
        XCTAssertEqual(title.name, "리듬 여행자")
    }

    func testNoTwoTitlesShareAName() {
        let names = PlayerLevel.titles.map { $0.name } + Achievement.allCases.map { $0.title }
        XCTAssertEqual(Set(names).count, names.count)
    }

    func testTheChoiceIsSavedAndUsedOnTheCard() throws {
        var settings = GameSettings()
        XCTAssertNil(settings.chosenTitle)
        settings.chosenTitle = "첫 클리어"
        let data = try JSONEncoder().encode(settings)
        let loaded = try JSONDecoder().decode(GameSettings.self, from: data)
        XCTAssertEqual(loaded.chosenTitle, "첫 클리어")
        XCTAssertEqual(loaded.restored.chosenTitle, "첫 클리어")
        let progress = PlayerProgress(clears: 1)
        let summary = PlayerSummary(stats: PlayerStats(), progress: progress, chosenTitle: "없는 칭호")
        XCTAssertEqual(summary.title.name, "새내기")
        XCTAssertTrue(summary.shareText.hasPrefix("Rhythm Dodge 레벨 1 · 새내기"))
    }
}
