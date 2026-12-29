enum SongOrder: String, CaseIterable, Identifiable, Sendable {
    case standard
    case unfinished
    case easiest
    case hardest
    case slowest
    case fastest
    case mostPlayed
    case recent

    var id: Self { self }

    var title: String {
        switch self {
        case .standard: "기본 순서"
        case .unfinished: "못 깬 곡부터"
        case .easiest: "쉬운 곡부터"
        case .hardest: "어려운 곡부터"
        case .slowest: "느린 곡부터"
        case .fastest: "빠른 곡부터"
        case .mostPlayed: "많이 한 곡부터"
        case .recent: "최근에 한 곡부터"
        }
    }

    func sorted(
        _ songs: [Song],
        isCleared: (Song) -> Bool,
        level: (Song) -> Int = { _ in 0 },
        plays: (Song) -> Int = { _ in 0 },
        recent: [String] = []
    ) -> [Song] {
        switch self {
        case .standard:
            songs
        case .unfinished:
            songs.filter { !isCleared($0) } + songs.filter(isCleared)
        case .easiest:
            songs.sorted { (level($0), $0.beatsPerMinute) < (level($1), $1.beatsPerMinute) }
        case .hardest:
            songs.sorted { (level($0), $0.beatsPerMinute) > (level($1), $1.beatsPerMinute) }
        case .slowest:
            songs.sorted { $0.beatsPerMinute < $1.beatsPerMinute }
        case .fastest:
            songs.sorted { $0.beatsPerMinute > $1.beatsPerMinute }
        case .mostPlayed:
            songs.sorted { plays($0) > plays($1) }
        case .recent:
            recent.compactMap { id in songs.first { $0.id == id } } + songs.filter { !recent.contains($0.id) }
        }
    }

    static func nextUnfinished(after song: Song, in songs: [Song], isCleared: (Song) -> Bool) -> Song? {
        guard let index = songs.firstIndex(of: song) else {
            return nil
        }
        return (songs[(index + 1)...] + songs[..<index]).first { !isCleared($0) }
    }
}
