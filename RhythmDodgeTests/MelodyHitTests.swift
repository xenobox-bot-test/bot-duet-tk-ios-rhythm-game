import XCTest
@testable import RhythmDodge

@MainActor
final class MelodyHitTests: XCTestCase {
    private func synthesizer(_ song: Song = Song.library[0]) -> SongSynthesizer {
        SongSynthesizer(song: song, sampleRate: 22_050)
    }

    func testEveryLaneRisesAndStaysInTheSongsScale() {
        for song in Song.library {
            let pitches = Lane.allCases.map { HitSound.pitch(of: $0, in: song) }
            XCTAssertEqual(pitches, pitches.sorted(), song.id)
            XCTAssertEqual(Set(pitches).count, Lane.allCases.count, song.id)
            for pitch in pitches {
                let semitone = 12 * log2(pitch / 880)
                XCTAssertTrue(song.mood.scale.contains { abs($0 - semitone) < 0.001 }, song.id)
            }
        }
    }

    func testOnlyTheMelodyChangesWithTheLane() {
        for sound in HitSound.allCases {
            for judgement in [Judgement.perfect, .good] {
                let lanes = Lane.allCases.map { sound.samples(for: judgement, in: $0, using: synthesizer()) }
                XCTAssertEqual(Set(lanes).count, sound == .melody ? 3 : 1, sound.title)
                XCTAssertTrue(lanes.joined().allSatisfy { abs($0) <= 1 }, sound.title)
            }
        }
    }

    func testTheClapAndTheDropFadeAwayQuickly() {
        let shared = synthesizer()
        for samples in [shared.clap(volume: 0.6), shared.drop(frequency: 620, volume: 0.6)] {
            let start = samples.prefix(samples.count / 4).map(abs).max() ?? 0
            let end = samples.suffix(samples.count / 10).map(abs).max() ?? 1
            XCTAssertGreaterThan(start, 0.4)
            XCTAssertLessThan(end, start / 10)
        }
        XCTAssertEqual(shared.clap(volume: 0.6), shared.clap(volume: 0.6))
    }

    func testThePreviewPlaysEveryLaneOnlyForTheMelody() {
        let shared = synthesizer()
        for sound in HitSound.allCases {
            let single = sound.samples(for: .perfect, using: shared)
            let count = sound == .melody ? 3 : 1
            XCTAssertEqual(sound.previewSamples(using: shared).count, single.count * count, sound.title)
        }
    }

    func testFeedbackAcceptsEveryHitSound() {
        for sound in HitSound.allCases {
            var settings = GameSettings()
            settings.hitSound = sound
            settings.usesHaptics = false
            let feedback = LiveFeedback(song: Song.library[0], settings: settings)
            for lane in Lane.allCases {
                feedback.play(.judged(Note(id: 0, kind: .beat, lane: lane, time: 1), .perfect, nil))
                feedback.play(.judged(Note(id: 0, kind: .beat, lane: lane, time: 1), .good, .late))
            }
            feedback.stop()
        }
    }
}
