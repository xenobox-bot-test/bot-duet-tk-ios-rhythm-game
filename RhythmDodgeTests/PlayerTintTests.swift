import XCTest
@testable import RhythmDodge

@MainActor
final class PlayerTintTests: XCTestCase {
    private func makeFlow(_ defaults: UserDefaults) -> AppFlow {
        AppFlow(
            store: HighScoreStore(defaults: defaults),
            streaks: DailyStreakStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            progressStore: PlayerProgressStore(defaults: defaults),
            statsStore: PlayerStatsStore(defaults: defaults),
            missionStore: DailyMissionStore(defaults: defaults)
        )
    }

    private func components(of color: UIColor) -> [CGFloat] {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: nil)
        return [red, green, blue]
    }

    func testColorsOpenWithAchievementsAndTheChoiceIsKept() throws {
        let name = "tints-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = makeFlow(defaults)
        flow.choose(PlayerTint.sky)
        XCTAssertEqual(flow.tint, .white)

        flow.start(autoPlays: true)
        guard case .playing(let session) = flow.screen else {
            return XCTFail("playing")
        }
        _ = session.frame(at: 0)
        _ = session.frame(at: session.chart.duration)
        flow.finish(cleared: true)
        XCTAssertGreaterThan(flow.achievements.count, 0)
        flow.choose(PlayerTint.sky)
        XCTAssertEqual(flow.tint, .sky)
        XCTAssertEqual(makeFlow(defaults).tint, .sky)
        flow.choose(PlayerTint.pink)
        XCTAssertEqual(flow.tint, .sky)
    }

    func testEveryColorCanBeOpened() {
        let targets = PlayerTint.allCases.map(\.target)
        XCTAssertEqual(targets, targets.sorted())
        XCTAssertLessThanOrEqual(targets.last ?? .max, Achievement.allCases.count)
        XCTAssertEqual(PlayerTint.hint(for: 0), "업적 1개를 더 모으면 하늘 색이 열려요")
        XCTAssertEqual(PlayerTint.hint(for: 6), "업적 2개를 더 모으면 보라 색이 열려요")
        XCTAssertEqual(PlayerTint.hint(for: Achievement.allCases.count), "모든 색을 열었어요")
    }

    func testOnlyTheRainbowChangesWithTheBeat() throws {
        for tint in PlayerTint.allCases {
            XCTAssertEqual(tint.hue(atBeat: 0), tint.hue, tint.title)
            XCTAssertEqual(tint.hue(atBeat: 4) != tint.hue, tint == .rainbow, tint.title)
        }
        XCTAssertEqual(try XCTUnwrap(PlayerTint.rainbow.hue(atBeat: 4)), 0.25, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(PlayerTint.rainbow.hue(atBeat: 20)), 0.25, accuracy: 0.001)
        XCTAssertEqual(PlayerTint.hint(for: 12), "업적 3개를 더 모으면 무지개 색이 열려요")
    }

    func testTheRainbowPlayerChangesColorUnlessMotionIsReduced() {
        for reducesMotion in [false, true] {
            let session = GameSession(chart: Chart(notes: [], approachTime: 1, duration: 9, beatDuration: 0.5))
            let scene = GameScene(
                session: session,
                size: CGSize(width: 300, height: 600),
                tint: .rainbow,
                reducesMotion: reducesMotion
            )
            scene.update(0)
            let first = components(of: scene.playerColor)
            for step in 1...30 {
                scene.update(Double(step) * 0.1)
            }
            let change = zip(first, components(of: scene.playerColor)).map { abs($0 - $1) }.max() ?? 0
            XCTAssertEqual(change > 0.1, !reducesMotion)
        }
    }

    func testTheSceneDrawsThePlayerInTheChosenColor() {
        let session = GameSession(chart: Chart(notes: [], approachTime: 1, duration: 5))
        for tint in PlayerTint.allCases {
            let scene = GameScene(session: session, size: CGSize(width: 300, height: 600), tint: tint)
            for (shown, wanted) in zip(components(of: scene.playerColor), components(of: tint.fillColor)) {
                XCTAssertEqual(shown, wanted, accuracy: 0.01, tint.title)
            }
        }
    }
}
