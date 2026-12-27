import XCTest
@testable import RhythmDodge

@MainActor
private final class PreviewSpy: SongPreview {
    var onInterruption: (() -> Void)?
    private(set) var calls: [String] = []

    func play(_ song: Song) { calls.append(song.id) }
    func play(_ sound: HitSound) { calls.append(sound.rawValue) }
    func stop() { calls.append("stop") }
}

@MainActor
final class SongPreviewTests: XCTestCase {
    private func withFlow(_ body: (AppFlow, PreviewSpy) -> Void) throws {
        let name = "preview-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let spy = PreviewSpy()
        body(AppFlow(settingsStore: SettingsStore(defaults: defaults), preview: spy), spy)
    }

    func testChoosingASongPlaysItAndChoosingAgainStopsIt() throws {
        try withFlow { flow, spy in
            XCTAssertNil(flow.previewedSong)
            flow.select(Song.library[1])
            XCTAssertEqual(flow.previewedSong, Song.library[1])
            flow.select(Song.library[2])
            XCTAssertEqual(flow.song, Song.library[2])
            flow.select(Song.library[2])
            XCTAssertNil(flow.previewedSong)
            XCTAssertEqual(flow.song, Song.library[2])
            XCTAssertEqual(spy.calls, ["midnight-drive", "red-wave", "stop"])
        }
    }

    func testStartingAnythingStopsThePreviewOnce() throws {
        try withFlow { flow, spy in
            flow.select(Song.library[1])
            flow.start()
            flow.showSelection()
            flow.select(Song.library[1])
            flow.startPractice()
            flow.showSelection()
            flow.select(Song.library[1])
            flow.startDaily()
            XCTAssertEqual(
                spy.calls,
                ["midnight-drive", "stop", "midnight-drive", "stop", "midnight-drive", "stop"]
            )
        }
    }

    func testChoosingAHitSoundPlaysItOnce() throws {
        try withFlow { flow, spy in
            flow.select(Song.library[1])
            flow.settings.hitSound = .drum
            XCTAssertNil(flow.previewedSong)
            flow.settings.usesHaptics = false
            XCTAssertEqual(spy.calls, ["midnight-drive", "stop", "drum"])
        }
    }

    func testLosingTheSoundStopsThePreview() throws {
        try withFlow { flow, spy in
            flow.select(Song.library[1])
            spy.onInterruption?()
            XCTAssertNil(flow.previewedSong)
            XCTAssertEqual(flow.song, Song.library[1])
            XCTAssertEqual(spy.calls, ["midnight-drive", "stop"])
        }
    }

    func testMusicOffMeansNoPreview() throws {
        try withFlow { flow, spy in
            flow.select(Song.library[1])
            flow.settings.playsMusic = false
            XCTAssertNil(flow.previewedSong)
            flow.select(Song.library[2])
            XCTAssertNil(flow.previewedSong)
            XCTAssertEqual(flow.song, Song.library[2])
            XCTAssertEqual(spy.calls, ["midnight-drive", "stop"])
        }
    }
}
