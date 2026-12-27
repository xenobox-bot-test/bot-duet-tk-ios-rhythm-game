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

    func testTheChoiceIsSavedAndUnknownOnesFallBack() throws {
        var settings = GameSettings()
        settings.backdrop = .rain
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
        let unknown = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"backdrop":"snow","playsMusic":false}"#.utf8))
        XCTAssertEqual(unknown.backdrop, .stars)
        XCTAssertFalse(unknown.playsMusic)
    }
}
