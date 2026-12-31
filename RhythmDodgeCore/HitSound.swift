import Foundation

enum HitSound: String, CaseIterable, Codable, Identifiable, Sendable {
    case bell
    case wood
    case drum
    case clap
    case drop
    case melody

    var id: Self { self }

    var title: String {
        switch self {
        case .bell: "종"
        case .wood: "나무"
        case .drum: "북"
        case .clap: "손뼉"
        case .drop: "물방울"
        case .melody: "멜로디"
        }
    }

    func previewSamples(using synthesizer: SongSynthesizer) -> [Float] {
        let lanes = self == .melody ? Lane.allCases : [.center]
        return lanes.flatMap { samples(for: .perfect, in: $0, using: synthesizer) }
    }

    func samples(
        for judgement: Judgement,
        in lane: Lane = .center,
        using synthesizer: SongSynthesizer
    ) -> [Float] {
        let isPerfect = judgement == .perfect
        return switch self {
        case .bell:
            synthesizer.tone(frequency: isPerfect ? 1320 : 880, duration: 0.12, volume: isPerfect ? 0.35 : 0.3)
        case .wood:
            synthesizer.tone(frequency: isPerfect ? 720 : 540, duration: 0.05, volume: isPerfect ? 0.6 : 0.5)
        case .drum:
            synthesizer.tone(frequency: isPerfect ? 210 : 165, duration: 0.14, volume: isPerfect ? 0.7 : 0.6)
        case .clap:
            synthesizer.clap(volume: isPerfect ? 0.6 : 0.4)
        case .drop:
            synthesizer.drop(frequency: isPerfect ? 620 : 460, volume: isPerfect ? 0.6 : 0.5)
        case .melody:
            synthesizer.tone(
                frequency: Self.pitch(of: lane, in: synthesizer.song) * (isPerfect ? 1 : 0.5),
                duration: 0.25,
                volume: isPerfect ? 0.4 : 0.35
            )
        }
    }

    static func pitch(of lane: Lane, in song: Song) -> Double {
        880 * pow(2, song.mood.scale[lane.rawValue * 2] / 12)
    }
}
