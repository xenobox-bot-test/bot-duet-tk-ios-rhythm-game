import Foundation

enum HitSound: String, CaseIterable, Codable, Identifiable, Sendable {
    case bell
    case wood
    case drum

    var id: Self { self }

    var title: String {
        switch self {
        case .bell: "종"
        case .wood: "나무"
        case .drum: "북"
        }
    }

    func samples(for judgement: Judgement, using synthesizer: SongSynthesizer) -> [Float] {
        let isPerfect = judgement == .perfect
        return switch self {
        case .bell:
            synthesizer.tone(frequency: isPerfect ? 1320 : 880, duration: 0.12, volume: isPerfect ? 0.35 : 0.3)
        case .wood:
            synthesizer.tone(frequency: isPerfect ? 720 : 540, duration: 0.05, volume: isPerfect ? 0.6 : 0.5)
        case .drum:
            synthesizer.tone(frequency: isPerfect ? 210 : 165, duration: 0.14, volume: isPerfect ? 0.7 : 0.6)
        }
    }
}
