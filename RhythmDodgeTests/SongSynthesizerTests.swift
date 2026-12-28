import XCTest
@testable import RhythmDodge

final class SongSynthesizerTests: XCTestCase {
    private let sampleRate = 8000.0

    func testLoopLengthMatchesTheBeat() {
        for song in Song.library {
            let synthesizer = SongSynthesizer(song: song, sampleRate: sampleRate)
            let seconds = Double(synthesizer.loop().count) / sampleRate
            XCTAssertEqual(seconds, song.beatDuration * Double(song.beatsPerBar * 8), accuracy: 1 / sampleRate, song.id)
        }
    }

    func testLoopIsAudibleAndNeverClips() {
        for song in Song.library {
            let peak = SongSynthesizer(song: song, sampleRate: sampleRate).loop().map(abs).max() ?? 0
            XCTAssertGreaterThan(peak, 0.3, song.id)
            XCTAssertLessThan(peak, 1, song.id)
        }
    }

    func testTheSecondHalfOfTheLoopIsFuller() {
        for song in Song.library {
            let samples = SongSynthesizer(song: song, sampleRate: sampleRate).loop()
            let changes = zip(samples.dropFirst(), samples).map { abs($0 - $1) }
            let half = changes.count / 2
            let first = changes[..<half].reduce(0, +)
            let second = changes[half...].reduce(0, +)
            XCTAssertGreaterThan(second, first, song.id)
        }
    }

    func testEverySongSoundsDifferent() {
        let loops = Song.library.map { SongSynthesizer(song: $0, sampleRate: sampleRate).loop() }
        XCTAssertEqual(Set(loops).count, Song.library.count)
    }

    func testMoodChangesTheMelodyButNotTheBeat() {
        let dark = Song(id: "a", title: "a", beatsPerMinute: 120, beatCount: 8, seed: 5)
        let bright = Song(id: "a", title: "a", beatsPerMinute: 120, beatCount: 8, seed: 5, mood: .bright)
        let first = SongSynthesizer(song: dark, sampleRate: sampleRate).loop()
        let second = SongSynthesizer(song: bright, sampleRate: sampleRate).loop()
        XCTAssertEqual(first.count, second.count)
        XCTAssertNotEqual(first, second)
    }

    func testAWaltzHasItsKickOnTheFirstOfThreeBeats() throws {
        for song in Song.library where song.isWaltz {
            let samples = SongSynthesizer(song: song, sampleRate: sampleRate).loop()
            let window = Int(0.04 * sampleRate)
            let levels = (0..<24).map { index in
                let start = Int(Double(index) * song.beatDuration * sampleRate)
                return samples[start..<(start + window)].map(abs).reduce(0, +)
            }
            for bar in 0..<8 {
                XCTAssertGreaterThan(levels[bar * 3], levels[bar * 3 + 1], song.id)
                XCTAssertGreaterThan(levels[bar * 3], levels[bar * 3 + 2], song.id)
            }
        }
    }

    func testSameSongSoundsTheSame() {
        let synthesizer = SongSynthesizer(song: Song.library[1], sampleRate: sampleRate)
        XCTAssertEqual(synthesizer.loop(), synthesizer.loop())
    }

    func testBeatsAreLouderThanTheMomentBeforeThem() {
        let song = Song.library[0]
        let samples = SongSynthesizer(song: song, sampleRate: sampleRate).loop()
        let beat = Int(song.beatDuration * sampleRate)
        let window = Int(0.04 * sampleRate)
        for index in 1..<32 {
            let start = beat * index
            let before = samples[(start - window)..<start].map(abs).reduce(0, +)
            let after = samples[start..<(start + window)].map(abs).reduce(0, +)
            XCTAssertGreaterThan(after, before)
        }
    }
}
