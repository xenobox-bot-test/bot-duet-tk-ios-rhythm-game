import Foundation

struct SelectionStore {
    private static let songKey = "selection.song"
    private static let difficultyKey = "selection.difficulty"
    private static let pinnedKey = "selection.pinned"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var song: Song? {
        let id = defaults.string(forKey: Self.songKey)
        return Song.library.first { $0.id == id }
    }

    var difficulty: Difficulty? {
        defaults.string(forKey: Self.difficultyKey).flatMap(Difficulty.init(rawValue:))
    }

    var pinnedSongIDs: Set<String> {
        Set(defaults.stringArray(forKey: Self.pinnedKey) ?? [])
    }

    func save(pinnedSongIDs: Set<String>) {
        defaults.set(pinnedSongIDs.sorted(), forKey: Self.pinnedKey)
    }

    func save(_ song: Song) {
        guard Song.library.contains(song) else {
            return
        }
        defaults.set(song.id, forKey: Self.songKey)
    }

    func save(_ difficulty: Difficulty) {
        defaults.set(difficulty.rawValue, forKey: Self.difficultyKey)
    }
}
