import AVFoundation

@MainActor
protocol SongPreview: AnyObject {
    var onInterruption: (() -> Void)? { get set }
    var volume: Float { get set }
    func play(_ song: Song)
    func play(_ sound: HitSound)
    func play(_ chime: ResultChime)
    func stop()
}

@MainActor
final class LiveSongPreview: SongPreview {
    private static let loudest: Float = 0.7

    var onInterruption: (() -> Void)?
    var volume: Float = 1 {
        didSet {
            player.volume = Self.loudest * volume
        }
    }

    private let watcher = AudioInterruptionWatcher()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 22_050, channels: 1)
    private var engine: AVAudioEngine?

    func play(_ song: Song) {
        if engine != nil {
            player.stop()
        }
        let samples = SongSynthesizer(song: song, sampleRate: 22_050).loop()
        guard let buffer = AVAudioPCMBuffer.mono(samples, format: format), startEngine() else {
            return
        }
        player.scheduleBuffer(buffer, at: nil, options: .loops)
        player.play()
        watcher.start(for: engine) { [weak self] interruption in
            self?.handle(interruption)
        }
    }

    func play(_ sound: HitSound) {
        playOnce { sound.previewSamples(using: $0) }
    }

    func play(_ chime: ResultChime) {
        playOnce { chime.samples(using: $0) }
    }

    private func playOnce(_ makeSamples: (SongSynthesizer) -> [Float]) {
        if engine != nil {
            player.stop()
        }
        let samples = makeSamples(SongSynthesizer(song: Song.library[0], sampleRate: 22_050))
        guard let buffer = AVAudioPCMBuffer.mono(samples, format: format), startEngine() else {
            return
        }
        player.scheduleBuffer(buffer, at: nil, options: [])
        player.play()
    }

    func stop() {
        watcher.stop()
        guard let engine else {
            return
        }
        player.stop()
        engine.stop()
    }

    private func handle(_ interruption: AudioInterruption) {
        guard interruption != .engineReset || engine?.isRunning != true else {
            return
        }
        onInterruption?()
    }

    private func startEngine() -> Bool {
        let engine = self.engine ?? makeEngine()
        self.engine = engine
        if !engine.isRunning {
            try? AVAudioSession.sharedInstance().setCategory(.ambient)
            try? engine.start()
        }
        return engine.isRunning
    }

    private func makeEngine() -> AVAudioEngine {
        let engine = AVAudioEngine()
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        player.volume = Self.loudest * volume
        return engine
    }
}
