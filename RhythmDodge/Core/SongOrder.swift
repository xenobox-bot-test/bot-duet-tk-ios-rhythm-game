enum SongOrder: String, CaseIterable, Identifiable, Sendable {
    case standard
    case unfinished
    case closest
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
        case .closest: "다음 등급이 가까운 곡부터"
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
        recent: [String] = [],
        gap: (Song) -> Double? = { _ in nil }
    ) -> [Song] {
        switch self {
        case .standard:
            songs
        case .unfinished:
            songs.filter { !isCleared($0) } + songs.filter(isCleared)
        case .closest:
            Self.closestFirst(songs, isCleared: isCleared, gap: gap)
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

    private static func closestFirst(
        _ songs: [Song],
        isCleared: (Song) -> Bool,
        gap: (Song) -> Double?
    ) -> [Song] {
        var near: [(song: Song, gap: Double)] = []
        var uncleared: [Song] = []
        var done: [Song] = []
        for song in songs {
            if let left = gap(song) {
                near.append((song: song, gap: left))
            } else if isCleared(song) {
                done.append(song)
            } else {
                uncleared.append(song)
            }
        }
        near.sort { $0.gap < $1.gap }
        return near.map { $0.song } + uncleared + done
    }

    static func nextUnfinished(after song: Song, in songs: [Song], isCleared: (Song) -> Bool) -> Song? {
        guard let index = songs.firstIndex(of: song) else {
            return nil
        }
        return (songs[(index + 1)...] + songs[..<index]).first { !isCleared($0) }
    }
}
