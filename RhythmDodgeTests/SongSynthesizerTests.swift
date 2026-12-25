import XCTest
@testable import RhythmDodge

final class SongSynthesizerTests: XCTestCase {
    private let sampleRate = 8000.0

    func testLoopLengthMatchesTheBeat() {
        for song in Song.library {
            let synthesizer = SongSynthesizer(song: song, sampleRate: sampleRate)
            let seconds = Double(synthesizer.loop().count) / sampleRate
            XCTAssertEqual(seconds, song.beatDuration * 8, accuracy: 1 / sampleRate, song.id)
        }
    }

    func testLoopIsAudibleAndNeverClips() {
        let samples = SongSynthesizer(song: Song.library[0], sampleRate: sampleRate).loop()
        XCTAssertGreaterThan(samples.map(abs).max() ?? 0, 0.3)
        XCTAssertLessThanOrEqual(samples.map(abs).max() ?? 0, 1)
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
        for index in 1..<8 {
            let start = beat * index
            let before = samples[(start - window)..<start].map(abs).reduce(0, +)
            let after = samples[start..<(start + window)].map(abs).reduce(0, +)
            XCTAssertGreaterThan(after, before)
        }
    }
}
