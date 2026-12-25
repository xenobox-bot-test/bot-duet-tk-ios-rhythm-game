import AVFoundation
import UIKit

@MainActor
protocol GameFeedback: AnyObject {
    func prepare()
    func start()
    func pause()
    func resume()
    func stop()
    func play(_ event: GameEvent)
}

@MainActor
final class LiveFeedback: GameFeedback {
    private enum Effect: CaseIterable {
        case perfect
        case good
        case miss
        case obstacle
        case shield
        case block
    }

    private let settings: GameSettings
    private let engine = AVAudioEngine()
    private let music = AVAudioPlayerNode()
    private let effects = AVAudioPlayerNode()
    private let loop: AVAudioPCMBuffer?
    private let effectBuffers: [Effect: AVAudioPCMBuffer]
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)

    init(song: Song, settings: GameSettings) {
        self.settings = settings
        let synthesizer = SongSynthesizer(song: song, sampleRate: 22_050)
        let format = AVAudioFormat(standardFormatWithSampleRate: synthesizer.sampleRate, channels: 1)
        loop = Self.buffer(synthesizer.loop(), format: format)
        var buffers: [Effect: AVAudioPCMBuffer] = [:]
        for effect in Effect.allCases {
            let samples = switch effect {
            case .perfect: synthesizer.tone(frequency: 1320, duration: 0.12, volume: 0.35)
            case .good: synthesizer.tone(frequency: 880, duration: 0.12, volume: 0.3)
            case .miss: synthesizer.tone(frequency: 160, duration: 0.15, volume: 0.3)
            case .shield: synthesizer.tone(frequency: 1760, duration: 0.3, volume: 0.35)
            case .block: synthesizer.tone(frequency: 520, duration: 0.25, volume: 0.45)
            case .obstacle: synthesizer.tone(frequency: 90, duration: 0.3, volume: 0.7)
            }
            buffers[effect] = Self.buffer(samples, format: format)
        }
        effectBuffers = buffers
        engine.attach(music)
        engine.attach(effects)
        engine.connect(music, to: engine.mainMixerNode, format: format)
        engine.connect(effects, to: engine.mainMixerNode, format: format)
    }

    func prepare() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        lightImpact.prepare()
        heavyImpact.prepare()
        guard startEngine(), let loop, settings.playsMusic else {
            return
        }
        music.scheduleBuffer(loop, at: nil, options: .loops)
    }

    func start() {
        guard engine.isRunning else {
            return
        }
        music.play()
        effects.play()
    }

    func pause() {
        music.pause()
        effects.pause()
    }

    func resume() {
        guard startEngine() else {
            return
        }
        music.play()
        effects.play()
    }

    func stop() {
        music.stop()
        effects.stop()
        engine.stop()
    }

    func play(_ event: GameEvent) {
        switch event {
        case .judged(let note, .perfect, _) where note.kind == .shield,
             .judged(let note, .good, _) where note.kind == .shield:
            play(.shield)
            vibrate(lightImpact)
        case .judged(_, .perfect, _):
            play(.perfect)
            vibrate(lightImpact)
        case .judged(_, .good, _):
            play(.good)
            vibrate(lightImpact, intensity: 0.6)
        case .judged(_, .miss, _):
            play(.miss)
        case .obstacleBlocked:
            play(.block)
            vibrate(lightImpact)
        case .obstacleHit:
            play(.obstacle)
            vibrate(heavyImpact)
        case .obstacleDodged, .finished:
            break
        }
    }

    private func vibrate(_ generator: UIImpactFeedbackGenerator, intensity: CGFloat = 1) {
        if settings.usesHaptics {
            generator.impactOccurred(intensity: intensity)
        }
    }

    private func play(_ effect: Effect) {
        guard settings.playsEffects, engine.isRunning, let buffer = effectBuffers[effect] else {
            return
        }
        effects.scheduleBuffer(buffer, at: nil, options: .interrupts)
    }

    private func startEngine() -> Bool {
        if !engine.isRunning {
            try? engine.start()
        }
        return engine.isRunning
    }

    private static func buffer(_ samples: [Float], format: AVAudioFormat?) -> AVAudioPCMBuffer? {
        guard let format,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else {
            return nil
        }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        for (index, sample) in samples.enumerated() {
            channel[index] = sample
        }
        return buffer
    }
}
