import Foundation

struct SongSynthesizer: Sendable {
    let song: Song
    let sampleRate: Double

    var beatsPerLoop: Int {
        song.beatsPerBar * 8
    }

    private var stepsPerChord: Int {
        song.beatsPerBar * 4
    }

    var loopLength: Int {
        Int((Double(beatsPerLoop) * song.beatDuration * sampleRate).rounded())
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

        for step in 0..<(beatsPerLoop * 2) {
            let start = Int((Double(step) / 2 * song.beatDuration * sampleRate).rounded())
            let isSecondHalf = step >= beatsPerLoop
            let beat = step / 2 % song.beatsPerBar
            if step.isMultiple(of: 2), !song.isWaltz || beat == 0 {
                mix(kick, into: &samples, at: start)
            } else {
                mix(hat(using: &generator), into: &samples, at: start)
            }
            if isSecondHalf, song.isWaltz ? step.isMultiple(of: 2) && beat > 0 : step % 4 == 2 {
                mix(snare, into: &samples, at: start)
            }

            let root = song.mood.roots[step / stepsPerChord % song.mood.roots.count]
            let isStrong = step.isMultiple(of: song.isWaltz ? 6 : 4)
            if !song.isWaltz || step.isMultiple(of: 2) {
                let intervals: [Double] = isStrong ? [0] : song.isWaltz ? [7, 12] : [0, 7, 12]
                let semitone = root + (intervals.randomElement(using: &generator) ?? 0)
                let bass = basses[semitone] ?? self.bass(semitone: semitone)
                basses[semitone] = bass
                mix(bass, into: &samples, at: start)
            }

            let position = step % stepsPerChord
            if let note = motif[position], isSecondHalf || isStrong {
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

    func drop(frequency: Double, volume: Double) -> [Float] {
        render(duration: 0.11) { time in
            let bend = time + 5.5 * time * time
            return sin(2 * .pi * frequency * bend) * exp(-time * 30) * volume
        }
    }

    func clap(volume: Double) -> [Float] {
        var generator = SeededGenerator(seed: 7)
        return render(duration: 0.12) { time in
            let noise = Double.random(in: -1...1, using: &generator)
            let fade = time < 0.024
                ? exp(-time.truncatingRemainder(dividingBy: 0.012) * 180)
                : exp(-(time - 0.024) * 45)
            return noise * fade * volume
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
        (0..<stepsPerChord).map { step in
            let note = song.mood.scale.randomElement(using: &generator)
            let isKept = Double.random(in: 0..<1, using: &generator) < 0.55
            return step.isMultiple(of: song.isWaltz ? 2 : 4) || isKept ? note : nil
        }
    }

    private func lead(semitone: Double) -> [Float] {
        let frequency = 440 * pow(2, semitone / 12)
        let duration = song.beatDuration * 0.9
        return render(duration: duration) { time in
            song.instrument.sample(frequency: frequency, at: time, duration: duration)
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
