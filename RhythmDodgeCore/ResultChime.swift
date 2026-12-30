import Foundation

struct ResultChime: Equatable, Sendable {
    static let step: TimeInterval = 0.11
    static let ring: TimeInterval = 0.5

    let semitones: [Double]

    init(rank: GameResult.Rank) {
        semitones = switch rank {
        case .s: [0, 4, 7, 12, 16, 19]
        case .a: [0, 4, 7, 12]
        case .b: [0, 4, 7]
        case .c: [0, 4]
        case .failed: [-5, -9]
        }
    }

    var duration: TimeInterval {
        Double(semitones.count - 1) * Self.step + Self.ring
    }

    func samples(using synthesizer: SongSynthesizer) -> [Float] {
        let rate = synthesizer.sampleRate
        var samples = Array(repeating: Float.zero, count: Int(duration * rate))
        for (index, semitone) in semitones.enumerated() {
            let start = Int(Double(index) * Self.step * rate)
            let tone = synthesizer.tone(frequency: 523.25 * pow(2, semitone / 12), duration: Self.ring, volume: 0.22)
            for (offset, value) in tone.enumerated() where start + offset < samples.count {
                samples[start + offset] += value
            }
        }
        return samples
    }
}
