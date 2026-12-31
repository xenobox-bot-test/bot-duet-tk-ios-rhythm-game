import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class FireworkTests: XCTestCase {
    private func fireworks(
        after hits: Int,
        backdrop: Backdrop = .stars,
        isShown: Bool = true,
        isHoliday: Bool = false,
        reducesMotion: Bool = false
    ) -> GameScene {
        let notes = (0..<52).map { Note(id: $0, kind: .beat, lane: .center, time: 1 + Double($0) * 0.25) }
        let chart = Chart(notes: notes, approachTime: 1, duration: 20)
        let scene = GameScene(
            session: GameSession(chart: chart, autoPlays: true, bestCombo: 49),
            size: CGSize(width: 300, height: 600),
            backdrop: backdrop,
            showsFireworks: isShown,
            holiday: isHoliday ? .newYearsEve : nil,
            reducesMotion: reducesMotion
        )
        scene.update(100)
        for index in 0..<hits {
            scene.update(101.01 + Double(index) * 0.25)
        }
        return scene
    }

    func testFireworksGoOffAtFiftyHitsAndNotBefore() {
        XCTAssertEqual(fireworks(after: 49).fireworks, 0)
        let scene = fireworks(after: 50)
        XCTAssertEqual(scene.fireworks, Firework.show(combo: 50, isHoliday: false).count)
        XCTAssertEqual(scene.shownComboRecord, ComboRecord.text)
        XCTAssertTrue(scene.fireworkHeights.allSatisfy { $0 > scene.size.height / 2 })
    }

    func testAHolidayAddsMore() {
        let usual = fireworks(after: 50).fireworks
        let holiday = fireworks(after: 50, isHoliday: true).fireworks
        XCTAssertEqual(holiday, usual + Firework.holidayBursts)
    }

    func testNoneWithoutABackdropOrWithLessMotion() {
        XCTAssertEqual(fireworks(after: 50, backdrop: .plain).fireworks, 0)
        XCTAssertEqual(fireworks(after: 50, reducesMotion: true).fireworks, 0)
    }

    func testTheyCanBeTurnedOff() throws {
        XCTAssertEqual(fireworks(after: 50, isShown: false).fireworks, 0)
        var settings = GameSettings()
        XCTAssertTrue(settings.showsFireworks)
        settings.showsFireworks = false
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
        XCTAssertTrue(try JSONDecoder().decode(GameSettings.self, from: Data("{}".utf8)).showsFireworks)
    }

    func testLongerCombosEarnMoreUpToALimit() {
        let counts = [0, 50, 100, 200, 300, 900].map { Firework.show(combo: $0, isHoliday: false).count }
        XCTAssertEqual(counts, [0, 1, 2, 3, 4, 4])
        XCTAssertEqual(Firework.show(combo: 150, isHoliday: true), Firework.show(combo: 150, isHoliday: true))
    }

    func testEveryBurstStaysOnTheScreen() {
        for combo in stride(from: 50, through: 600, by: 50) {
            for firework in Firework.show(combo: combo, isHoliday: true) {
                XCTAssertTrue((0...1).contains(firework.x))
                XCTAssertTrue((0.6...0.9).contains(firework.y))
                XCTAssertTrue((0..<1).contains(firework.hue))
                XCTAssertGreaterThan(firework.reach, 0)
            }
        }
        XCTAssertEqual(Firework.angle(ofSpark: 0), 0)
        XCTAssertEqual(Firework.angle(ofSpark: Firework.sparks), 2 * .pi, accuracy: 0.0001)
    }
}
