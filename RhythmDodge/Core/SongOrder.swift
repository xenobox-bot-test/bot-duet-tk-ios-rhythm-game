enum SongOrder: String, CaseIterable, Identifiable, Sendable {
    case standard
    case unfinished
    case slowest
    case fastest

    var id: Self { self }

    var title: String {
        switch self {
        case .standard: "기본 순서"
        case .unfinished: "못 깬 곡부터"
        case .slowest: "느린 곡부터"
        case .fastest: "빠른 곡부터"
        }
    }

    func sorted(_ songs: [Song], isCleared: (Song) -> Bool) -> [Song] {
        switch self {
        case .standard:
            songs
        case .unfinished:
            songs.filter { !isCleared($0) } + songs.filter(isCleared)
        case .slowest:
            songs.sorted { $0.beatsPerMinute < $1.beatsPerMinute }
        case .fastest:
            songs.sorted { $0.beatsPerMinute > $1.beatsPerMinute }
        }
    }

    static func nextUnfinished(after song: Song, in songs: [Song], isCleared: (Song) -> Bool) -> Song? {
        guard let index = songs.firstIndex(of: song) else {
            return nil
        }
        return (songs[(index + 1)...] + songs[..<index]).first { !isCleared($0) }
    }
}
