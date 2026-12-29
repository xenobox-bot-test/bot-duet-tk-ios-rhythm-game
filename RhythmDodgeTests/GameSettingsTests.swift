import SwiftUI
import XCTest
@testable import RhythmDodge

@MainActor
private final class SettingsRecorder {
    var settings: GameSettings?
}

@MainActor
final class GameSettingsTests: XCTestCase {
    private let note = Note(id: 0, kind: .beat, lane: .left, time: 1)

    private func engine(offset: TimeInterval) -> GameEngine {
        GameEngine(chart: Chart(notes: [note], approachTime: 1, duration: 5), inputOffset: offset)
    }

    private func board(offset: TimeInterval, hits: Int) -> ScoreBoard {
        var board = ScoreBoard()
        (0..<hits).forEach { _ in board.record(.good, offset: offset) }
        return board
    }

    func testEachOutputKeepsItsOwnOffset() throws {
        XCTAssertEqual(AudioOutput(ports: [.builtInSpeaker]), .phone)
        XCTAssertEqual(AudioOutput(ports: [.headphones]), .phone)
        XCTAssertEqual(AudioOutput(ports: []), .phone)
        XCTAssertEqual(AudioOutput(ports: [.bluetoothA2DP]), .wireless)
        var settings = GameSettings()
        settings.setInputOffset(milliseconds: 20)
        settings.use(.wireless)
        XCTAssertEqual(settings.inputOffsetMilliseconds, 20)
        settings.setInputOffset(milliseconds: 150)
        settings.use(.phone)
        XCTAssertEqual(settings.inputOffsetMilliseconds, 20)
        let data = try JSONEncoder().encode(settings)
        var loaded = try JSONDecoder().decode(GameSettings.self, from: data)
        XCTAssertEqual(loaded, settings)
        XCTAssertEqual(loaded.restored, loaded)
        loaded.use(.wireless)
        XCTAssertEqual(loaded.inputOffsetMilliseconds, 150)
        XCTAssertEqual(loaded.audioOutput, .wireless)
    }

    func testTheFlowSavesTheOffsetOfTheConnectedOutput() throws {
        let name = "output-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = SettingsStore(defaults: defaults)
        let flow = AppFlow(store: HighScoreStore(defaults: defaults), settingsStore: store)
        flow.adapt(to: .wireless)
        flow.settings.setInputOffset(milliseconds: 120)
        flow.adapt(to: .phone)
        XCTAssertEqual(flow.settings.inputOffsetMilliseconds, 0)
        XCTAssertEqual(store.load().audioOutput, .phone)
        flow.adapt(to: .wireless)
        XCTAssertEqual(store.load().inputOffsetMilliseconds, 120)
    }

    func testCalmerMotionIsOffAtFirstAndKept() throws {
        XCTAssertFalse(GameSettings().calmsMotion)
        XCTAssertFalse(EnvironmentValues().calmsMotion)
        var settings = GameSettings()
        settings.calmsMotion = true
        let data = try JSONEncoder().encode(settings)
        XCTAssertTrue(try JSONDecoder().decode(GameSettings.self, from: data).calmsMotion)
        XCTAssertFalse(settings.restored.calmsMotion)
        for preset in SettingsPreset.allCases {
            XCTAssertTrue(preset.applied(to: settings).calmsMotion)
        }
    }

    func testRestoringKeepsWhatBelongsToThePlayer() {
        XCTAssertEqual(GameSettings().restored, GameSettings())
        var settings = GameSettings()
        settings.setInputOffset(milliseconds: 40)
        settings.remindsDaily = true
        settings.reminderHour = 8
        settings.weeklyGoal = WeeklyGoal.allCases.last ?? .off
        let personal = settings
        XCTAssertEqual(settings.restored, personal)
        settings.setMusic(percent: 30)
        settings.hidesScore = true
        settings.backdrop = .rain
        settings.neverFails = true
        XCTAssertNotEqual(settings, personal)
        XCTAssertEqual(settings.restored, personal)
    }

    func testOffsetIsSteppedAndClamped() {
        var settings = GameSettings()
        settings.setInputOffset(milliseconds: 33)
        XCTAssertEqual(settings.inputOffsetMilliseconds, 35)
        XCTAssertEqual(settings.inputOffset, 0.035, accuracy: 0.0001)
        settings.setInputOffset(milliseconds: -999)
        XCTAssertEqual(settings.inputOffsetMilliseconds, -200)
    }

    func testLateOffsetTurnsAConstantDelayIntoPerfect() {
        var game = engine(offset: 0.1)
        _ = game.advance(to: 1.1)
        XCTAssertEqual(game.tap(.left, at: 1.1), [.judged(note, .perfect)])
    }

    func testLateOffsetKeepsTheNoteUntilTheShiftedWindowEnds() {
        var game = engine(offset: 0.1)
        XCTAssertEqual(game.advance(to: 1.21), [])
        XCTAssertEqual(game.tap(.left, at: 1.21), [.judged(note, .good, .late)])
        var missed = engine(offset: 0.1)
        XCTAssertEqual(missed.advance(to: 1.23), [.judged(note, .miss)])
    }

    func testEarlyOffsetShiftsTheJudgement() {
        var game = engine(offset: -0.1)
        XCTAssertEqual(game.tap(.left, at: 0.9), [.judged(note, .perfect)])
    }

    func testSuggestionNeedsEnoughConsistentHits() {
        let settings = GameSettings()
        XCTAssertNil(settings.suggestedOffset(for: board(offset: 0.06, hits: 9)))
        XCTAssertNil(settings.suggestedOffset(for: board(offset: 0.01, hits: 30)))
        XCTAssertEqual(settings.suggestedOffset(for: board(offset: 0.06, hits: 10)), 60)
        XCTAssertEqual(settings.suggestedOffset(for: board(offset: -0.04, hits: 10)), -40)
    }

    func testSuggestionBuildsOnTheCurrentOffset() {
        var settings = GameSettings()
        settings.setInputOffset(milliseconds: 40)
        XCTAssertEqual(settings.suggestedOffset(for: board(offset: 0.02, hits: 20)), 60)
        settings.setInputOffset(milliseconds: 200)
        XCTAssertNil(settings.suggestedOffset(for: board(offset: 0.05, hits: 20)))
    }

    func testFlowSavesSettingsAndUsesThem() throws {
        let name = "settings-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = SettingsStore(defaults: defaults)
        XCTAssertEqual(store.load(), GameSettings())

        let recorder = SettingsRecorder()
        let flow = AppFlow(settingsStore: store, makeFeedback: { _, settings in
            recorder.settings = settings
            return nil
        })
        flow.settings.playsMusic = false
        flow.settings.setInputOffset(milliseconds: 25)
        flow.start()
        XCTAssertEqual(recorder.settings, flow.settings)
        XCTAssertEqual(SettingsStore(defaults: defaults).load(), flow.settings)
        XCTAssertFalse(store.load().playsMusic)
    }

    func testHitSoundsAreDifferentAndSaved() throws {
        let synthesizer = SongSynthesizer(song: Song.library[0], sampleRate: 8000)
        for judgement in [Judgement.perfect, .good] {
            let sounds = HitSound.allCases.map { $0.samples(for: judgement, using: synthesizer) }
            XCTAssertEqual(Set(sounds).count, HitSound.allCases.count)
            for samples in sounds {
                let peak = samples.map(abs).max() ?? 0
                XCTAssertGreaterThan(peak, 0.2)
                XCTAssertLessThan(peak, 1)
            }
        }
        var settings = GameSettings()
        settings.hitSound = .wood
        let data = try JSONEncoder().encode(settings)
        XCTAssertEqual(try JSONDecoder().decode(GameSettings.self, from: data), settings)
        let old = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"playsMusic":false}"#.utf8))
        XCTAssertEqual(old.hitSound, .bell)
    }

    func testVolumesAreSteppedKeptAndSilencedByTheSwitches() throws {
        var settings = GameSettings()
        XCTAssertEqual([settings.musicVolume, settings.effectsVolume], [1, 1])
        settings.setMusic(percent: 43)
        settings.setEffects(percent: 0)
        XCTAssertEqual([settings.musicPercent, settings.effectsPercent], [40, 10])
        settings.setEffects(percent: 500)
        XCTAssertEqual(settings.effectsPercent, 100)
        let copy = try JSONDecoder().decode(GameSettings.self, from: JSONEncoder().encode(settings))
        XCTAssertEqual(copy, settings)
        settings.playsMusic = false
        XCTAssertEqual(settings.musicVolume, 0)
        XCTAssertEqual(settings.musicPercent, 40)
        let old = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"playsMusic":true}"#.utf8))
        XCTAssertEqual(old.musicPercent, 100)
    }

    func testBrokenSettingsFallBackToDefaults() throws {
        let name = "settings-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(Data("broken".utf8), forKey: "settings")
        XCTAssertEqual(SettingsStore(defaults: defaults).load(), GameSettings())
    }
}
