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

    func testMySettingsComeBackWithoutTouchingPersonalParts() throws {
        let name = "my-settings-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = SettingsStore(defaults: defaults)
        XCTAssertNil(store.mine)
        var liked = GameSettings()
        liked.noteSpeed = .fastest
        liked.showsTimingRing = true
        liked.setInputOffset(milliseconds: 30)
        store.save(mine: liked)
        var current = SettingsPreset.easygoing.applied(to: GameSettings())
        current.setInputOffset(milliseconds: -20)
        current.remindsDaily = true
        let changed = current.applying(try XCTUnwrap(store.mine))
        XCTAssertEqual(changed.noteSpeed, .fastest)
        XCTAssertTrue(changed.showsTimingRing)
        XCTAssertFalse(changed.ticksOnBeats)
        XCTAssertEqual(changed.inputOffsetMilliseconds, -20)
        XCTAssertTrue(changed.remindsDaily)
        XCTAssertEqual(store.load(), GameSettings())
    }

    func testMySettingsMoveToANewPhone() throws {
        let name = "my-settings-\(UUID().uuidString)"
        let old = try XCTUnwrap(UserDefaults(suiteName: name))
        let new = try XCTUnwrap(UserDefaults(suiteName: "\(name)-new"))
        defer {
            old.removePersistentDomain(forName: name)
            new.removePersistentDomain(forName: "\(name)-new")
        }
        var liked = GameSettings()
        liked.noteSize = .large
        SettingsStore(defaults: old).save(mine: liked)
        let data = try XCTUnwrap(Backup(defaults: old).data)
        try XCTUnwrap(Backup(data: data)).restore(to: new)
        XCTAssertEqual(SettingsStore(defaults: new).mine, liked)
    }
}
