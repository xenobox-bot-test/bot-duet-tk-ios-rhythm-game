import XCTest
@testable import RhythmDodge

final class SettingsTopicTests: XCTestCase {
    func testAnEmptySearchShowsEverything() {
        XCTAssertEqual(SettingsTopic.matching(""), SettingsTopic.allCases)
        XCTAssertEqual(SettingsTopic.matching("  "), SettingsTopic.allCases)
    }

    func testSettingsAreFoundByTheirNamesAndByOtherWords() {
        XCTAssertEqual(SettingsTopic.matching("노트 숨"), [.hidden])
        XCTAssertEqual(SettingsTopic.matching("볼륨"), [.volume])
        XCTAssertEqual(SettingsTopic.matching("박수"), [.hitSound])
        XCTAssertEqual(SettingsTopic.matching("하트"), [.hitEffect])
        XCTAssertEqual(SettingsTopic.matching("이어폰"), [.offset])
        XCTAssertEqual(SettingsTopic.matching("멀미"), [.calm])
        XCTAssertEqual(SettingsTopic.matching("메트로놈"), [.ticks])
        XCTAssertTrue(SettingsTopic.matching("perfect").contains(.strict))
        XCTAssertEqual(SettingsTopic.matching("없는 설정"), [])
    }

    func testEveryNameFindsItsOwnSetting() {
        XCTAssertEqual(Set(SettingsTopic.allCases.map(\.title)).count, SettingsTopic.allCases.count)
        for topic in SettingsTopic.allCases {
            XCTAssertTrue(SettingsTopic.matching(topic.title).contains(topic), topic.title)
        }
    }

    func testEachSwitchChangesOnlyItsOwnSetting() {
        var changed: [GameSettings] = []
        for topic in SettingsTopic.allCases {
            guard let toggle = topic.toggle else {
                continue
            }
            var settings = GameSettings()
            settings[keyPath: toggle].toggle()
            XCTAssertNotEqual(settings, GameSettings(), topic.title)
            XCTAssertFalse(changed.contains(settings), topic.title)
            changed.append(settings)
        }
        XCTAssertGreaterThan(changed.count, 20)
    }
}
