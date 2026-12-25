import Foundation

struct SongSynthesizer: Sendable {
    static let beatsPerLoop = 32
    static let stepsPerChord = 16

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
        let motif = self.motif(using: &generator)
        let kick = self.kick()
        let snare = self.snare(using: &generator)
        var basses: [Double: [Float]] = [:]
        var leads: [Double: [Float]] = [:]

        for step in 0..<(Self.beatsPerLoop * 2) {
            let start = Int((Double(step) / 2 * song.beatDuration * sampleRate).rounded())
            let isSecondHalf = step >= Self.beatsPerLoop
            if step.isMultiple(of: 2) {
                mix(kick, into: &samples, at: start)
            } else {
                mix(hat(using: &generator), into: &samples, at: start)
            }
            if isSecondHalf, step % 4 == 2 {
                mix(snare, into: &samples, at: start)
            }

            let root = song.mood.roots[step / Self.stepsPerChord % song.mood.roots.count]
            let intervals: [Double] = step.isMultiple(of: 4) ? [0] : [0, 7, 12]
            let semitone = root + (intervals.randomElement(using: &generator) ?? 0)
            let bass = basses[semitone] ?? self.bass(semitone: semitone)
            basses[semitone] = bass
            mix(bass, into: &samples, at: start)

            let position = step % Self.stepsPerChord
            if let note = motif[position], isSecondHalf || position.isMultiple(of: 4) {
                let lead = leads[note] ?? self.lead(semitone: note)
                leads[note] = lead
                mix(lead, into: &samples, at: start)
            }
        }
        return samples.map { min(max($0 * 0.85, -1), 1) }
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

    private func snare(using generator: inout SeededGenerator) -> [Float] {
        let count = Int(0.12 * sampleRate)
        return (0..<count).map { index in
            let decay = exp(-Double(index) / sampleRate * 35)
            return Float(Double.random(in: -1...1, using: &generator) * decay * 0.16)
        }
    }

    private func motif(using generator: inout SeededGenerator) -> [Double?] {
        (0..<Self.stepsPerChord).map { step in
            let note = song.mood.scale.randomElement(using: &generator)
            let isKept = Double.random(in: 0..<1, using: &generator) < 0.55
            return step.isMultiple(of: 4) || isKept ? note : nil
        }
    }

    private func lead(semitone: Double) -> [Float] {
        let frequency = 440 * pow(2, semitone / 12)
        return render(duration: song.beatDuration * 0.9) { time in
            let wave = sin(2 * .pi * frequency * time) + 0.25 * sin(6 * .pi * frequency * time)
            return wave * min(time * 200, 1) * exp(-time * 7) * 0.13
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
        let count = min(sound.count, samples.count - start)
        guard count > 0 else {
            return
        }
        for offset in 0..<count {
            samples[start + offset] += sound[offset]
        }
    }
}
