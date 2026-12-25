import XCTest
@testable import RhythmDodge

@MainActor
final class NoteSpeedTests: XCTestCase {
    func testFasterNotesAppearLaterWithoutMovingTheirTiming() {
        let chart = Chart(song: Song.library[0], difficulty: .normal)
        let fast = chart.paced(by: .fast)
        XCTAssertEqual(fast.approachTime, chart.approachTime / 1.25, accuracy: 0.0001)
        XCTAssertEqual(fast.notes, chart.notes)
        XCTAssertEqual(fast.duration, chart.duration)
        XCTAssertEqual(fast.beatDuration, chart.beatDuration)
        XCTAssertEqual(chart.paced(by: .normal), chart)
    }

    func testEveryChartStartsWithAnEmptyFieldAtEverySpeed() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let chart = Chart(song: song, difficulty: difficulty)
                for speed in NoteSpeed.allCases {
                    let paced = chart.paced(by: speed)
                    let name = "\(song.id) \(difficulty.rawValue) \(speed.title)"
                    XCTAssertGreaterThanOrEqual(paced.notes.first?.time ?? 0, paced.approachTime, name)
                    XCTAssertGreaterThan(paced.approachTime, 0.5, name)
                }
            }
        }
    }

    func testFasterNotesAreHigherOnTheFieldAtTheSameMoment() throws {
        let chart = Chart(song: Song.library[0], difficulty: .normal)
        let note = try XCTUnwrap(chart.notes.first)
        let layout = FieldLayout(size: CGSize(width: 300, height: 600))
        let heights = NoteSpeed.allCases.map { speed in
            let spawner = NoteSpawner(chart: chart.paced(by: speed))
            return layout.y(progress: spawner.progress(of: note, at: note.time - 0.5))
        }
        XCTAssertEqual(heights, heights.sorted())
        XCTAssertEqual(Set(heights).count, NoteSpeed.allCases.count)
    }

    func testFlowUsesTheChosenSpeed() throws {
        let name = "speed-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(settingsStore: SettingsStore(defaults: defaults))
        flow.settings.noteSpeed = .fastest
        flow.start()
        guard case .playing(let session) = flow.screen else {
            return XCTFail("not playing")
        }
        XCTAssertEqual(session.chart, Chart(song: flow.song, difficulty: flow.difficulty).paced(by: .fastest))
        XCTAssertEqual(SettingsStore(defaults: defaults).load().noteSpeed, .fastest)
        flow.showSelection()
    }

    func testSettingsSavedBeforeNoteSpeedAreKept() throws {
        let saved = #"{"playsMusic":false,"playsEffects":true,"usesHaptics":false,"inputOffsetMilliseconds":35}"#
        let settings = try JSONDecoder().decode(GameSettings.self, from: Data(saved.utf8))
        XCTAssertFalse(settings.playsMusic)
        XCTAssertFalse(settings.usesHaptics)
        XCTAssertEqual(settings.inputOffsetMilliseconds, 35)
        XCTAssertEqual(settings.noteSpeed, .normal)
    }

    func testAnUnknownSpeedFallsBackToNormal() throws {
        let saved = #"{"playsMusic":false,"noteSpeed":9}"#
        let settings = try JSONDecoder().decode(GameSettings.self, from: Data(saved.utf8))
        XCTAssertFalse(settings.playsMusic)
        XCTAssertEqual(settings.noteSpeed, .normal)
    }
}
