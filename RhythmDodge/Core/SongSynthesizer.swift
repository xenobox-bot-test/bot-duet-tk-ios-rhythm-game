import Foundation

struct SongSynthesizer: Sendable {
    static let beatsPerLoop = 8

    let song: Song
    let sampleRate: Double

    var loopLength: Int {
        Int((Double(Self.beatsPerLoop) * song.beatDuration * sampleRate).rounded())
    }

    func loopPosition(at time: TimeInterval) -> Int {
        Int((max(time, 0) * sampleRate).rounded()) % loopLength
    }

    func loop() -> [Float] {
        var samples = [Float](repeating: 0, count: loopLength)
        var generator = SeededGenerator(seed: song.seed)

        for step in 0..<(Self.beatsPerLoop * 2) {
            let start = Int((Double(step) / 2 * song.beatDuration * sampleRate).rounded())
            if step.isMultiple(of: 2) {
                mix(kick(), into: &samples, at: start)
            } else {
                mix(hat(using: &generator), into: &samples, at: start)
            }
            let semitone = song.mood.scale.randomElement(using: &generator) ?? 0
            mix(bass(semitone: semitone), into: &samples, at: start)
        }
        return samples.map { min(max($0, -1), 1) }
    }

    func tone(frequency: Double, duration: TimeInterval, volume: Double) -> [Float] {
        render(duration: duration) { time in
            sin(2 * .pi * frequency * time) * exp(-time * 6 / duration) * volume
        }
    }

    private func kick() -> [Float] {
        render(duration: 0.18) { time in
            let phase = 2 * .pi * (50 * time + 6 * (1 - exp(-time * 30)))
            return sin(phase) * exp(-time * 18) * 0.6
        }
    }

    private func hat(using generator: inout SeededGenerator) -> [Float] {
        let count = Int(0.05 * sampleRate)
        return (0..<count).map { index in
            let decay = exp(-Double(index) / sampleRate * 80)
            return Float(Double.random(in: -1...1, using: &generator) * decay * 0.15)
        }
    }

    private func bass(semitone: Double) -> [Float] {
        let frequency = 55 * pow(2, semitone / 12)
        return render(duration: song.beatDuration * 0.45) { time in
            let wave = sin(2 * .pi * frequency * time) + 0.4 * sin(4 * .pi * frequency * time)
            return wave * exp(-time * 6) * 0.22
        }
    }

    private func render(duration: TimeInterval, _ wave: (TimeInterval) -> Double) -> [Float] {
        (0..<Int(duration * sampleRate)).map { Float(wave(Double($0) / sampleRate)) }
    }

    private func mix(_ sound: [Float], into samples: inout [Float], at start: Int) {
        for (offset, value) in sound.enumerated() where start + offset < samples.count {
            samples[start + offset] += value
        }
    }
}
