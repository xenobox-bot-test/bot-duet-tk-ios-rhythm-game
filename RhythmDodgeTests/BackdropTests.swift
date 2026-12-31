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

    func testFirefliesBubblesAndEmbersRiseAndPetalsFall() {
        let size = CGSize(width: 300, height: 600)
        for (backdrop, direction) in [(Backdrop.fireflies, CGFloat(1)), (.bubbles, 1), (.embers, 1), (.petals, -1)] {
            var field = StarField(count: 20, seed: 7, speed: backdrop.speed, sway: backdrop.sway, rises: backdrop.rises)
            let before = field.stars.map { field.position(of: $0, in: size).y }
            field.advance(to: 0, isFever: false)
            field.advance(to: 0.2, isFever: false)
            for (star, old) in zip(field.stars, before) {
                let moved = field.position(of: star, in: size).y - old
                XCTAssertTrue(moved * direction > 0 || abs(moved) > size.height / 2)
            }
        }
    }

    func testBubblesAreBigOutlinesAndEmbersAreSmall() {
        XCTAssertEqual(Backdrop.allCases.filter(\.isHollow), [.bubbles])
        let bubbles = scene(.bubbles).backdropSizes
        let embers = scene(.embers).backdropSizes
        XCTAssertEqual(bubbles.count, Backdrop.bubbles.count)
        XCTAssertEqual(embers.count, Backdrop.embers.count)
        XCTAssertGreaterThan(bubbles.map(\.width).min() ?? 0, embers.map(\.height).max() ?? .infinity)
    }

    func testOnlyPetalsAndLeavesTurnAndOnlyFirefliesTwinkle() {
        for backdrop in Backdrop.allCases {
            XCTAssertEqual(backdrop.turn(at: 0.3) != 0, backdrop == .petals || backdrop == .leaves)
            let levels = stride(from: 0.0, to: 1, by: 0.01).map(backdrop.brightness)
            XCTAssertEqual(Set(levels).count > 1, backdrop == .fireflies)
            XCTAssertTrue(levels.allSatisfy { (0.19...1.01).contains($0) })
        }
        XCTAssertEqual(scene(.petals).backdropSizes.count, Backdrop.petals.count)
        XCTAssertEqual(scene(.fireflies).backdropSizes.count, Backdrop.fireflies.count)
    }

    func testTheBackdropFollowsTheSeason() throws {
        let expected: [Int: Backdrop] = [
            1: .snow, 2: .snow, 3: .petals, 5: .petals, 6: .fireflies,
            8: .fireflies, 9: .leaves, 11: .leaves, 12: .snow
        ]
        for (month, backdrop) in expected {
            XCTAssertEqual(Backdrop.seasonal(month: month), backdrop, "\(month)")
        }
        let calendar = DailyChallenge.calendar
        let october = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 10, day: 9)))
        let rainy = try XCTUnwrap(Song.library.first { $0.id == "summer-rain" })
        XCTAssertEqual(Backdrop.season.resolved(for: rainy, on: october, calendar: calendar), .leaves)
        XCTAssertEqual(Backdrop.automatic.resolved(for: rainy, on: october, calendar: calendar), .rain)
        XCTAssertEqual(scene(.leaves).backdropSizes.count, Backdrop.leaves.count)
    }

    func testAutomaticFollowsTheSong() throws {
        let rainy = try XCTUnwrap(Song.library.first { $0.id == "summer-rain" })
        XCTAssertEqual(Backdrop.automatic.resolved(for: rainy), .rain)
        XCTAssertEqual(Backdrop.automatic.resolved(for: Song.library[0]), .stars)
        XCTAssertEqual(Backdrop.automatic.resolved(for: nil), .stars)
        XCTAssertEqual(Backdrop.plain.resolved(for: rainy), .plain)
        XCTAssertEqual(Set(Song.library.map(\.backdrop)), [.stars, .rain, .snow, .petals, .fireflies, .bubbles, .embers])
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

    func testADarkerBackdropFadesEverythingBehindTheNotes() throws {
        let scenes = BackdropLight.allCases.map { light in
            GameScene(
                session: GameSession(chart: Chart(notes: [], approachTime: 1, duration: 5)),
                size: CGSize(width: 300, height: 600),
                backdropLight: light
            )
        }
        for scene in scenes {
            scene.update(100)
            scene.update(100.5)
        }
        let alphas = try scenes.map { try XCTUnwrap($0.backdropAlphas.max()) }
        XCTAssertGreaterThan(alphas[0], alphas[1])
        XCTAssertGreaterThan(alphas[1], alphas[2])
        XCTAssertGreaterThan(alphas[2], 0)
        XCTAssertEqual(GameSettings().backdropLight, .normal)
        var settings = GameSettings()
        settings.backdropLight = .dark
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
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
