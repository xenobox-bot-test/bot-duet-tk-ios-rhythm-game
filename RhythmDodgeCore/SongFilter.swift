import Foundation

enum SongFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case untried
    case calm
    case fast
    case bright
    case dark
    case waltz

    static let calmLimit = 105.0
    static let fastLimit = 134.0

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "모든 곡"
        case .untried: "안 해 본 곡"
        case .calm: "차분한 곡"
        case .fast: "신나는 곡"
        case .bright: "밝은 곡"
        case .dark: "어두운 곡"
        case .waltz: "왈츠"
        }
    }

    func includes(_ song: Song) -> Bool {
        switch self {
        case .all, .untried: true
        case .calm: song.beatsPerMinute < Self.calmLimit
        case .fast: song.beatsPerMinute >= Self.fastLimit
        case .bright: song.mood == .bright
        case .dark: song.mood == .dark
        case .waltz: song.isWaltz
        }
    }
}
