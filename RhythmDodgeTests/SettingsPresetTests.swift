import XCTest
@testable import RhythmDodge

final class SettingsPresetTests: XCTestCase {
    func testEachPresetIsRecognisedAndDifferent() {
        var seen: [GameSettings] = []
        for preset in SettingsPreset.allCases {
            let settings = preset.applied(to: GameSettings())
            XCTAssertEqual(SettingsPreset.current(in: settings), preset)
            XCTAssertFalse(seen.contains(settings))
            XCTAssertFalse(preset.title.isEmpty)
            XCTAssertFalse(preset.detail.isEmpty)
            seen.append(settings)
        }
        XCTAssertNil(SettingsPreset.current(in: GameSettings()))
    }

    func testThePlayersOwnChoicesStay() {
        var settings = GameSettings()
        settings.setMusic(percent: 40)
        settings.setInputOffset(milliseconds: 25)
        settings.noteColors = NoteColors.allCases.last ?? .standard
        settings.remindsDaily = true
        settings.neverFails = true
        settings.slidesToDodge = true
        for preset in SettingsPreset.allCases {
            let changed = preset.applied(to: settings)
            XCTAssertEqual(changed.musicPercent, 40)
            XCTAssertEqual(changed.inputOffsetMilliseconds, 25)
            XCTAssertEqual(changed.noteColors, settings.noteColors)
            XCTAssertTrue(changed.remindsDaily)
            XCTAssertTrue(changed.neverFails)
            XCTAssertTrue(changed.slidesToDodge)
        }
    }

    func testTheOrderOfPresetsDoesNotMatter() {
        let direct = SettingsPreset.focused.applied(to: GameSettings())
        let detour = SettingsPreset.focused.applied(to: SettingsPreset.expert.applied(to: GameSettings()))
        XCTAssertEqual(direct, detour)
    }

    func testThePresetsDoWhatTheySay() {
        let easy = SettingsPreset.easygoing.applied(to: GameSettings())
        XCTAssertEqual(easy.noteSpeed, .slow)
        XCTAssertTrue(easy.countsIn && easy.ticksOnBeats && easy.warnsBySound)
        let focused = SettingsPreset.focused.applied(to: GameSettings())
        XCTAssertTrue(focused.hidesScore)
        XCTAssertEqual(focused.backdrop, .plain)
        let expert = SettingsPreset.expert.applied(to: GameSettings())
        XCTAssertEqual(expert.rankTarget, .s)
        XCTAssertTrue(expert.showsBigCombo)
        XCTAssertFalse(expert.judgesStrictly)
    }
}
