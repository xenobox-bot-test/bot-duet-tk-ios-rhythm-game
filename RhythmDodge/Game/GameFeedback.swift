import AVFoundation
import UIKit

@MainActor
protocol GameFeedback: AnyObject {
    var onInterruption: (() -> Void)? { get set }
    func prepare(at time: TimeInterval)
    func start()
    func pause()
    func resume(at time: TimeInterval)
    func stop()
    func play(_ event: GameEvent)
    func beat()
    func warn(in lane: Lane)
    func hush()
    func apply(_ settings: GameSettings)
}

@MainActor
final class LiveFeedback: GameFeedback {
    private struct Hit: Hashable {
        let judgement: Judgement
        let lane: Lane
    }

    private enum Effect: CaseIterable {
        case miss
        case obstacle
        case shield
        case block
        case warning
        case tick
    }

    var onInterruption: (() -> Void)?

    private var settings: GameSettings
    private var isHushed = false
    private let synthesizer: SongSynthesizer
    private let watcher = AudioInterruptionWatcher()
    private let engine = AVAudioEngine()
    private let music = AVAudioPlayerNode()
    private let effects = AVAudioPlayerNode()
    private let warnings = AVAudioPlayerNode()
    private let ticks = AVAudioPlayerNode()
    private let format: AVAudioFormat?
    private let samples: [Float]
    private let effectBuffers: [Effect: AVAudioPCMBuffer]
    private let hitBuffers: [Hit: AVAudioPCMBuffer]
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let softImpact = UIImpactFeedbackGenerator(style: .soft)

    init(song: Song, settings: GameSettings) {
        self.settings = settings
        let synthesizer = SongSynthesizer(song: song, sampleRate: 22_050)
        let format = AVAudioFormat(standardFormatWithSampleRate: synthesizer.sampleRate, channels: 1)
        self.synthesizer = synthesizer
        self.format = format
        samples = synthesizer.loop()
        var buffers: [Effect: AVAudioPCMBuffer] = [:]
        for effect in Effect.allCases {
            let samples = switch effect {
            case .miss: synthesizer.tone(frequency: 160, duration: 0.15, volume: 0.3)
            case .shield: synthesizer.tone(frequency: 1760, duration: 0.3, volume: 0.35)
            case .block: synthesizer.tone(frequency: 520, duration: 0.25, volume: 0.45)
            case .obstacle: synthesizer.tone(frequency: 90, duration: 0.3, volume: 0.7)
            case .warning: synthesizer.tone(frequency: 330, duration: 0.14, volume: 0.45)
            case .tick: synthesizer.tone(frequency: 2200, duration: 0.04, volume: 0.35)
            }
            buffers[effect] = AVAudioPCMBuffer.mono(samples, format: format)
        }
        effectBuffers = buffers
        var hits: [Hit: AVAudioPCMBuffer] = [:]
        for lane in Lane.allCases {
            for judgement in [Judgement.perfect, .good] {
                let samples = settings.hitSound.samples(for: judgement, in: lane, using: synthesizer)
                hits[Hit(judgement: judgement, lane: lane)] = AVAudioPCMBuffer.mono(samples, format: format)
            }
        }
        hitBuffers = hits
        engine.attach(music)
        engine.attach(effects)
        engine.attach(warnings)
        engine.attach(ticks)
        engine.connect(music, to: engine.mainMixerNode, format: format)
        engine.connect(effects, to: engine.mainMixerNode, format: format)
        engine.connect(warnings, to: engine.mainMixerNode, format: format)
        engine.connect(ticks, to: engine.mainMixerNode, format: format)
        setVolumes()
    }

    func prepare(at time: TimeInterval) {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        lightImpact.prepare()
        heavyImpact.prepare()
        softImpact.prepare()
        watcher.start(for: engine) { [weak self] interruption in
            self?.handle(interruption)
        }
        if startEngine() {
            scheduleMusic(from: time)
        }
    }

    func start() {
        guard engine.isRunning else {
            return
        }
        music.play()
        effects.play()
        warnings.play()
        ticks.play()
    }

    func pause() {
        music.pause()
        effects.pause()
        warnings.pause()
        ticks.pause()
    }

    func resume(at time: TimeInterval) {
        let wasStopped = !engine.isRunning
        guard startEngine() else {
            return
        }
        if wasStopped {
            music.stop()
            scheduleMusic(from: time)
        }
        music.play()
        effects.play()
        warnings.play()
        ticks.play()
    }

    func stop() {
        watcher.stop()
        music.stop()
        effects.stop()
        warnings.stop()
        ticks.stop()
        engine.stop()
    }

    func play(_ event: GameEvent) {
        effects.pan = settings.pan(for: event.lane)
        switch event {
        case .judged(let note, .perfect, _) where note.kind != .beat,
             .judged(let note, .good, _) where note.kind != .beat:
            play(.shield)
            vibrate(lightImpact)
        case .judged(let note, .perfect, _):
            play(hitBuffers[Hit(judgement: .perfect, lane: note.lane)])
            vibrate(lightImpact)
        case .judged(let note, .good, _):
            play(hitBuffers[Hit(judgement: .good, lane: note.lane)])
            vibrate(lightImpact, intensity: 0.6)
        case .judged(_, .miss, _):
            play(.miss)
        case .holdCompleted:
            play(.shield)
            vibrate(lightImpact)
        case .feverStarted:
            play(.shield)
            vibrate(heavyImpact)
        case .holdBroken:
            play(.miss)
        case .obstacleBlocked:
            play(.block)
            vibrate(lightImpact)
        case .obstacleHit:
            play(.obstacle)
            vibrate(heavyImpact)
        case .obstacleDodged(_, isClose: true):
            vibrate(lightImpact)
        case .obstacleDodged, .finished:
            break
        }
    }

    func beat() {
        if settings.vibratesOnBeats {
            vibrate(softImpact, intensity: 0.7)
        }
        if settings.ticksOnBeats, settings.playsEffects, engine.isRunning, let buffer = effectBuffers[.tick] {
            ticks.scheduleBuffer(buffer, at: nil, options: .interrupts)
        }
    }

    func warn(in lane: Lane) {
        guard settings.warnsBySound, settings.playsEffects, engine.isRunning, let buffer = effectBuffers[.warning] else {
            return
        }
        warnings.pan = settings.pan(for: lane)
        warnings.scheduleBuffer(buffer, at: nil, options: .interrupts)
    }

    func hush() {
        isHushed = true
        setVolumes()
    }

    func apply(_ settings: GameSettings) {
        self.settings = settings
        setVolumes()
    }

    private func setVolumes() {
        music.volume = isHushed ? 0 : settings.musicVolume
        effects.volume = settings.effectsVolume
        warnings.volume = settings.effectsVolume
        ticks.volume = isHushed ? 0 : settings.effectsVolume
    }

    private func handle(_ interruption: AudioInterruption) {
        guard interruption != .engineReset || !engine.isRunning else {
            return
        }
        onInterruption?()
    }

    private func scheduleMusic(from time: TimeInterval) {
        guard let loop = AVAudioPCMBuffer.mono(samples, format: format) else {
            return
        }
        let position = synthesizer.loopPosition(at: time)
        if position > 0, let rest = AVAudioPCMBuffer.mono(Array(samples[position...]), format: format) {
            music.scheduleBuffer(rest, at: nil, options: [])
        }
        music.scheduleBuffer(loop, at: nil, options: .loops)
    }

    private func vibrate(_ generator: UIImpactFeedbackGenerator, intensity: CGFloat = 1) {
        if settings.usesHaptics {
            generator.impactOccurred(intensity: intensity)
        }
    }

    private func play(_ effect: Effect) {
        play(effectBuffers[effect])
    }

    private func play(_ buffer: AVAudioPCMBuffer?) {
        guard settings.playsEffects, engine.isRunning, let buffer else {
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
}
