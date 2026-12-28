extension Song {
    static let turboRate = 1.25
    static let fastestTurbo = 170.0
    private static let turboSuffix = "-turbo"

    var turbo: Song? {
        guard Song.library.contains(self) else {
            return nil
        }
        return Song(
            id: id + Self.turboSuffix,
            title: "\(title) 터보",
            beatsPerMinute: min(beatsPerMinute * Self.turboRate, Self.fastestTurbo),
            beatCount: beatCount,
            seed: seed,
            mood: mood,
            hue: hue,
            beatsPerBar: beatsPerBar
        )
    }

    var original: Song? {
        Song.library.first { $0.id + Self.turboSuffix == id }
    }
}

extension Chart {
    init(playing song: Song, difficulty: Difficulty, noteSeed: UInt64? = nil) {
        guard let original = song.original else {
            self.init(song: song.reseeded(noteSeed ?? song.seed), difficulty: difficulty)
            return
        }
        self = Chart(song: original.reseeded(noteSeed ?? original.seed), difficulty: difficulty)
            .played(at: song.beatsPerMinute / original.beatsPerMinute)
    }
}
