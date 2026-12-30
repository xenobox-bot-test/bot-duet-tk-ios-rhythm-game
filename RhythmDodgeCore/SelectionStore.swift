import Foundation

struct SelectionStore {
    private static let songKey = "selection.song"
    private static let difficultyKey = "selection.difficulty"
    private static let pinnedKey = "selection.pinned"
    private static let orderKey = "selection.order"
    private static let courseKey = "selection.course"
    private static let courseNameKey = "selection.course-name"
    private static let wordsKey = "selection.words"
    private static let duelLengthKey = "selection.duel-length"
    private static let duelNamesKey = "selection.duel-names"
    private static let duelHistoryKey = "selection.duel-history"
    private static let rivalsKey = "selection.rivals"
    private static let memosKey = "selection.memos"
    private static let hintsKey = "selection.hints"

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

    var songOrder: SongOrder? {
        defaults.string(forKey: Self.orderKey).flatMap(SongOrder.init(rawValue:))
    }

    var customSongIDs: [String] {
        defaults.stringArray(forKey: Self.courseKey) ?? []
    }

    var recentWords: [String] {
        defaults.stringArray(forKey: Self.wordsKey) ?? []
    }

    var memos: [String: String] {
        defaults.dictionary(forKey: Self.memosKey) as? [String: String] ?? [:]
    }

    func save(memos: [String: String]) {
        defaults.set(memos, forKey: Self.memosKey)
    }

    var duelLength: DuelLength {
        DuelLength(rawValue: defaults.integer(forKey: Self.duelLengthKey)) ?? .two
    }

    func save(_ length: DuelLength) {
        defaults.set(length.rawValue, forKey: Self.duelLengthKey)
    }

    var duelNames: DuelNames {
        DuelNames(typed: defaults.stringArray(forKey: Self.duelNamesKey) ?? [])
    }

    var duelHistory: DuelHistory {
        DuelHistory(wins: defaults.dictionary(forKey: Self.duelHistoryKey) as? [String: [Int]] ?? [:])
    }

    func save(_ history: DuelHistory) {
        defaults.set(history.wins, forKey: Self.duelHistoryKey)
    }

    func rival(for song: Song, difficulty: Difficulty) -> Int? {
        rivals[Self.rivalKey(song, difficulty)]
    }

    func save(rival score: Int?, for song: Song, difficulty: Difficulty) {
        var changed = rivals
        changed[Self.rivalKey(song, difficulty)] = score
        defaults.set(changed, forKey: Self.rivalsKey)
    }

    private var rivals: [String: Int] {
        defaults.dictionary(forKey: Self.rivalsKey) as? [String: Int] ?? [:]
    }

    private static func rivalKey(_ song: Song, _ difficulty: Difficulty) -> String {
        "\(song.id).\(difficulty.rawValue)"
    }

    var shownHints: [String: Int] {
        defaults.dictionary(forKey: Self.hintsKey) as? [String: Int] ?? [:]
    }

    func addShown(_ hint: FirstHint) {
        var hints = shownHints
        hints[hint.rawValue, default: 0] += 1
        defaults.set(hints, forKey: Self.hintsKey)
    }

    var customCourseName: String {
        defaults.string(forKey: Self.courseNameKey) ?? ""
    }

    func save(customCourseName: String) {
        defaults.set(customCourseName, forKey: Self.courseNameKey)
    }

    func save(customSongIDs: [String]) {
        defaults.set(customSongIDs, forKey: Self.courseKey)
    }

    func save(recentWords: [String]) {
        defaults.set(recentWords, forKey: Self.wordsKey)
    }

    func save(_ names: DuelNames) {
        defaults.set(names.typed, forKey: Self.duelNamesKey)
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

    func save(_ order: SongOrder) {
        defaults.set(order.rawValue, forKey: Self.orderKey)
    }

    func save(_ difficulty: Difficulty) {
        defaults.set(difficulty.rawValue, forKey: Self.difficultyKey)
    }
}
