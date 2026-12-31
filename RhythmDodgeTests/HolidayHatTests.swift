import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class HolidayHatTests: XCTestCase {
    private func scene(skin: PlayerSkin = .arrow, holiday: Holiday?) -> GameScene {
        GameScene(
            session: GameSession(chart: Chart(notes: [], approachTime: 1, duration: 5)),
            size: CGSize(width: 300, height: 600),
            skin: skin,
            holiday: holiday,
            reducesMotion: false
        )
    }

    func testThePlayerWearsAHatOnlyOnAHoliday() {
        XCTAssertFalse(scene(holiday: nil).playerWearsHat)
        for holiday in Holiday.allCases {
            XCTAssertTrue(scene(holiday: holiday).playerWearsHat, holiday.name)
        }
    }

    func testTheHatSitsOnTopOfEveryShape() throws {
        for skin in PlayerSkin.allCases {
            let height = try XCTUnwrap(scene(skin: skin, holiday: .christmas).hatHeight)
            let top = skin.path.boundingBox.maxY
            XCTAssertLessThan(height, top, skin.title)
            XCTAssertGreaterThan(height + HolidayHat.height, top, skin.title)
        }
    }

    func testEveryHolidayHasItsOwnHat() {
        let hats = Holiday.allCases.map(\.hat)
        for (index, hat) in hats.enumerated() {
            XCTAssertEqual(hats.firstIndex(of: hat), index)
        }
        XCTAssertEqual(Holiday.allCases.filter { $0.hat.hasBrim }, [.halloween])
        XCTAssertGreaterThan(Holiday.halloween.hat.trim.boundingBox.width, Holiday.christmas.hat.trim.boundingBox.width)
    }
}
