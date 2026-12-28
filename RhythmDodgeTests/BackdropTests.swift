import XCTest
@testable import RhythmDodge

@MainActor
final class BackdropTests: XCTestCase {
    private func scene(_ backdrop: Backdrop) -> GameScene {
        GameScene(
            session: GameSession(chart: Chart(notes: [], approachTime: 1, duration: 30)),
            size: CGSize(width: 300, height: 600),
            backdrop: backdrop,
            reducesMotion: false
        )
    }

    func testEachBackdropDrawsItsOwnShapes() {
        let stars = scene(.stars).backdropSizes
        XCTAssertEqual(stars.count, Backdrop.stars.count)
        XCTAssertTrue(stars.allSatisfy { abs($0.width - $0.height) < 0.01 })
        let rain = scene(.rain).backdropSizes
        XCTAssertEqual(rain.count, Backdrop.rain.count)
        XCTAssertTrue(rain.allSatisfy { $0.height > $0.width * 4 })
        XCTAssertTrue(scene(.plain).backdropSizes.isEmpty)
    }

    func testTheRainFallsFasterThanTheStars() {
        let stars = scene(.stars)
        let rain = scene(.rain)
        for time in [100.0, 101] {
            stars.update(time)
            rain.update(time)
        }
        XCTAssertGreaterThan(stars.starTravel, 0)
        XCTAssertEqual(rain.starTravel, stars.starTravel * Backdrop.rain.speed, accuracy: 0.0001)
    }

    func testSnowSwaysAndRainFallsStraight() {
        for (backdrop, sways) in [(Backdrop.snow, true), (.rain, false)] {
            var field = StarField(count: 5, seed: 7, speed: backdrop.speed, sway: backdrop.sway)
            let size = CGSize(width: 300, height: 600)
            let before = field.stars.map { field.position(of: $0, in: size).x }
            field.advance(to: 0, isFever: false)
            field.advance(to: 1, isFever: false)
            let after = field.stars.map { field.position(of: $0, in: size).x }
            XCTAssertEqual(before != after, sways)
        }
    }

    func testAutomaticFollowsTheSong() throws {
        let rainy = try XCTUnwrap(Song.library.first { $0.id == "summer-rain" })
        XCTAssertEqual(Backdrop.automatic.resolved(for: rainy), .rain)
        XCTAssertEqual(Backdrop.automatic.resolved(for: Song.library[0]), .stars)
        XCTAssertEqual(Backdrop.automatic.resolved(for: nil), .stars)
        XCTAssertEqual(Backdrop.plain.resolved(for: rainy), .plain)
        XCTAssertEqual(Set(Song.library.map(\.backdrop)), [.stars, .rain, .snow])
        let name = "backdrop-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(settingsStore: SettingsStore(defaults: defaults))
        flow.settings.backdrop = .automatic
        flow.select(rainy)
        flow.start()
        XCTAssertEqual(flow.backdrop, .rain)
        flow.settings.backdrop = .snow
        XCTAssertEqual(flow.backdrop, .snow)
        flow.showSelection()
    }

    func testTheChoiceIsSavedAndUnknownOnesFallBack() throws {
        var settings = GameSettings()
        settings.backdrop = .rain
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
        let unknown = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"backdrop":"meteors","playsMusic":false}"#.utf8))
        XCTAssertEqual(unknown.backdrop, .automatic)
        XCTAssertFalse(unknown.playsMusic)
    }
}
