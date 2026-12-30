import XCTest
@testable import RhythmDodge

@MainActor
private final class PreviewSpy: SongPreview {
    var onInterruption: (() -> Void)?
    var volume: Float = 0
    private(set) var calls: [String] = []
    private(set) var instruments: [Instrument] = []

    func play(_ song: Song) {
        calls.append(song.id)
        instruments.append(song.instrument)
    }
    func play(_ sound: HitSound) { calls.append(sound.rawValue) }
    func play(_ chime: ResultChime) { calls.append("chime-\(chime.semitones.count)") }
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

    func testChoosingAnInstrumentPlaysTheSongWithIt() throws {
        try withFlow { flow, spy in
            flow.settings.melody = .organ
            XCTAssertEqual(spy.instruments, [.organ])
            XCTAssertEqual(flow.previewedSong, flow.song)
            flow.settings.melody = nil
            XCTAssertEqual(spy.instruments, [.organ, flow.song.instrument])
            flow.settings.playsMusic = false
            flow.settings.melody = .guitar
            XCTAssertEqual(spy.instruments.count, 2)
            XCTAssertNil(flow.previewedSong)
        }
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

    func testThePreviewFollowsTheChosenVolumes() throws {
        try withFlow { flow, spy in
            flow.settings.setMusic(percent: 40)
            XCTAssertEqual(spy.volume, 0)
            flow.select(Song.library[1])
            XCTAssertEqual(spy.volume, 0.4)
            flow.settings.setMusic(percent: 70)
            XCTAssertEqual(spy.volume, 0.7)
            flow.settings.setEffects(percent: 30)
            flow.settings.hitSound = .drum
            XCTAssertEqual(spy.volume, 0.3)
            flow.select(Song.library[2])
            XCTAssertEqual(spy.volume, 0.7)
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

    func testTheResultPlaysAChimeUntilTheNextGame() throws {
        try withFlow { flow, spy in
            flow.start()
            flow.finish(cleared: false)
            let failed = ResultChime(rank: .failed).semitones.count
            XCTAssertEqual(spy.calls, ["chime-\(failed)"])
            flow.start()
            XCTAssertEqual(spy.calls, ["chime-\(failed)", "stop"])
        }
    }

    func testNoChimeWhenEffectsAreOff() throws {
        try withFlow { flow, spy in
            flow.settings.playsEffects = false
            flow.start()
            flow.finish(cleared: false)
            XCTAssertEqual(spy.calls, [])
        }
    }

    func testBetterRanksHaveLongerChimes() {
        let ranks: [GameResult.Rank] = [.c, .b, .a, .s]
        let chimes = ranks.map(ResultChime.init(rank:))
        for (worse, better) in zip(chimes, chimes.dropFirst()) {
            XCTAssertLessThan(worse.duration, better.duration)
            XCTAssertLessThan(worse.semitones.max() ?? 0, better.semitones.max() ?? 0)
        }
        XCTAssertEqual(Set(GameResult.Rank.allCases.map { ResultChime(rank: $0).semitones }).count, 5)
    }

    func testTheChimeStaysWithinTheLoudestLevel() {
        let synthesizer = SongSynthesizer(song: Song.library[0], sampleRate: 8_000)
        for rank in GameResult.Rank.allCases {
            let samples = ResultChime(rank: rank).samples(using: synthesizer)
            XCTAssertGreaterThan(samples.map(abs).max() ?? 0, 0.1)
            XCTAssertLessThanOrEqual(samples.map(abs).max() ?? 2, 1)
        }
    }

    func testACourseAndADuelEndWithAChime() throws {
        try withFlow { flow, spy in
            let failed = "chime-\(ResultChime(rank: .failed).semitones.count)"
            flow.start(Course.library[0])
            flow.finish(cleared: false)
            XCTAssertEqual(spy.calls, [failed])
            flow.startDuel()
            flow.finish(cleared: true)
            XCTAssertEqual(spy.calls, [failed, "stop"])
            flow.continueDuel()
            flow.finish(cleared: true)
            XCTAssertEqual(spy.calls, [failed, "stop", "chime-\(ResultChime(rank: .b).semitones.count)"])
        }
    }
}
