import Foundation

struct PlayerStats: Codable, Equatable, Sendable {
    static let trendLimit = 20
    static let usualCount = 5

    private(set) var plays = 0
    private(set) var clears = 0
    private(set) var fullCombos = 0
    private(set) var perfects = 0
    private(set) var bestCombo = 0
    private(set) var closeDodges = 0
    private(set) var seconds = 0.0
    private var recentAccuracies: [Double]?
    private var feverCount: Int?
    private var courseCount: Int?
    private var endlessSeconds: Int?
    private var playsByDay: [Int: Int]?
    private var playsByMonth: [Int: Int]?
    private var missionCount: Int?
    private var missionDayCount: Int?
    private var turboCount: Int?
    private var hiddenCount: Int?
    private var shuffledCount: Int?
    private var strictCount: Int?
    private var narrowCount: Int?
    private var untouchedCount: Int?
    private var longestDayStreak: Int?
    private var holdCount: Int?
    private var bonusCount: Int?
    private var perfectStreak: Int?
    private var songCounts: [String: Int]?
    private var lastSongs: [String]?
    private var lastPlays: [RecentPlay]?
    private var songAccuracies: [String: [Double]]?
    private var wallHits: [String: Int]?
    private var computerWinCount: Int?
    private var computerRaceCount: Int?
    private(set) var bestInnerBeat: Int?
    private var partPlays: [String: Int]?
    private var partAccuracies: [String: Double]?
    private var lastDays: [DaySummary.Day]?
    private var pickCount: Int?
    private var lastPickDay: Int?

    var fevers: Int {
        feverCount ?? 0
    }

    var missions: Int {
        missionCount ?? 0
    }

    var turboClears: Int {
        turboCount ?? 0
    }

    var hiddenClears: Int {
        hiddenCount ?? 0
    }

    var shuffledClears: Int {
        shuffledCount ?? 0
    }

    var strictClears: Int {
        strictCount ?? 0
    }

    var narrowClears: Int {
        narrowCount ?? 0
    }

    var untouchedClears: Int {
        untouchedCount ?? 0
    }

    var bestDayStreak: Int {
        longestDayStreak ?? 0
    }

    var computerWins: Int {
        computerWinCount ?? 0
    }

    var computerRecord: String? {
        guard let races = computerRaceCount else {
            return nil
        }
        return "\(computerWins.formatted())승 \((races - computerWins).formatted())패"
    }

    var bestPerfectStreak: Int {
        perfectStreak ?? 0
    }

    var holds: Int {
        holdCount ?? 0
    }

    var bonusNotes: Int {
        bonusCount ?? 0
    }

    func plays(of song: Song) -> Int {
        songCounts?[song.id] ?? 0
    }

    var recentPlays: [RecentPlay] {
        lastPlays ?? []
    }

    var dayRhythm: DayRhythm? {
        DayRhythm(plays: partPlays ?? [:], totals: partAccuracies ?? [:])
    }

    func daySummary(on date: Date, calendar: Calendar = DailyChallenge.calendar) -> DaySummary? {
        DaySummary(days: lastDays ?? [], on: date, calendar: calendar)
    }

    mutating func remember(_ result: GameResult, on date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let part = DayPart(date: date, calendar: calendar).rawValue
        partPlays = (partPlays ?? [:]).merging([part: 1], uniquingKeysWith: +)
        partAccuracies = (partAccuracies ?? [:]).merging([part: result.board.accuracy], uniquingKeysWith: +)
        lastDays = DaySummary.adding(
            accuracy: result.board.accuracy,
            clearedTitle: result.cleared ? "\(result.song.title) \(result.difficulty.title)" : nil,
            to: lastDays ?? [],
            on: date,
            calendar: calendar
        )
        lastPlays = Array(([RecentPlay(result, on: date)] + recentPlays).prefix(RecentPlay.limit))
    }

    var obstacleTroubles: [ObstacleTrouble] {
        ObstacleTrouble.sorted { wallHits?[$0.rawValue] }
    }

    var recentSongIDs: [String] {
        lastSongs ?? []
    }

    func trend(of song: Song, on difficulty: Difficulty) -> SongTrend? {
        songAccuracies?[Self.trendKey(song, difficulty)].flatMap(SongTrend.init(accuracies:))
    }

    func bestAccuracy(of song: Song, on difficulty: Difficulty) -> Double? {
        songAccuracies?[Self.trendKey(song, difficulty)]?.max()
    }

    func averageAccuracy(of song: Song, on difficulty: Difficulty) -> Double? {
        guard let accuracies = songAccuracies?[Self.trendKey(song, difficulty)], !accuracies.isEmpty else {
            return nil
        }
        return accuracies.reduce(0, +) / Double(accuracies.count)
    }

    func averageAccuracy(on difficulty: Difficulty) -> Double? {
        let accuracies = (songAccuracies ?? [:])
            .filter { $0.key.hasSuffix(".\(difficulty.rawValue)") }
            .flatMap(\.value)
        return accuracies.isEmpty ? nil : accuracies.reduce(0, +) / Double(accuracies.count)
    }

    private static func trendKey(_ song: Song, _ difficulty: Difficulty) -> String {
        "\(song.id).\(difficulty.rawValue)"
    }

    var favorite: (song: Song, plays: Int)? {
        Song.library
            .map { (song: $0, plays: plays(of: $0)) }
            .max { $0.plays < $1.plays }
            .flatMap { $0.plays > 1 ? $0 : nil }
    }

    var longestEndless: Int {
        endlessSeconds ?? 0
    }

    var courseClears: Int {
        courseCount ?? 0
    }

    var accuracyTrend: [Double] {
        recentAccuracies ?? []
    }

    var usualAccuracy: Double? {
        let recent = accuracyTrend.suffix(Self.usualCount)
        return recent.count == Self.usualCount ? recent.reduce(0, +) / Double(recent.count) : nil
    }

    var clearRate: Double {
        plays > 0 ? Double(clears) / Double(plays) : 0
    }

    var timeText: String {
        let minutes = Int(seconds / 60)
        return minutes < 60 ? "\(minutes)분" : "\(minutes / 60)시간 \(minutes % 60)분"
    }

    mutating func add(_ result: GameResult, seconds: TimeInterval) {
        plays += 1
        let song = result.song.original ?? result.song
        if Song.library.contains(where: { $0.id == song.id }) {
            songCounts = (songCounts ?? [:]).merging([song.id: 1], uniquingKeysWith: +)
            lastSongs = [song.id] + recentSongIDs.filter { $0 != song.id }
            let key = Self.trendKey(result.song, result.difficulty)
            let accuracies = (songAccuracies?[key] ?? []) + [result.board.accuracy]
            songAccuracies = (songAccuracies ?? [:]).merging([key: Array(accuracies.suffix(SongTrend.limit))]) { $1 }
        }
        perfects += result.board.count(of: .perfect)
        bestCombo = max(bestCombo, result.board.maxCombo)
        closeDodges += result.board.closeDodges
        for trouble in result.board.obstacleTroubles {
            wallHits = (wallHits ?? [:]).merging([trouble.guide.rawValue: trouble.hits], uniquingKeysWith: +)
        }
        feverCount = fevers + result.board.fevers
        perfectStreak = max(bestPerfectStreak, result.board.bestPerfectStreak)
        holdCount = holds + result.board.completedHolds
        bonusCount = bonusNotes + result.board.bonusNotes
        self.seconds += max(seconds, 0)
        recentAccuracies = Array((accuracyTrend + [result.board.accuracy]).suffix(Self.trendLimit))
        guard !result.isUnranked else {
            return
        }
        if let survived = result.survivedSeconds {
            endlessSeconds = max(longestEndless, survived)
        }
        clears += result.cleared ? 1 : 0
        if result.cleared, result.song.original != nil {
            turboCount = turboClears + 1
        }
        if result.cleared, result.challenges.contains(.hidden) {
            hiddenCount = hiddenClears + 1
        }
        if result.cleared, result.challenges.contains(.shuffled) {
            shuffledCount = shuffledClears + 1
        }
        if result.cleared, result.challenges.contains(.strict) {
            strictCount = strictClears + 1
        }
        if result.narrowClearText != nil {
            narrowCount = narrowClears + 1
        }
        if result.isUntouched {
            untouchedCount = untouchedClears + 1
        }
        if let wins = result.beatsComputer {
            computerRaceCount = (computerRaceCount ?? 0) + 1
            computerWinCount = computerWins + (wins ? 1 : 0)
        }
        fullCombos += result.isFullCombo ? 1 : 0
    }

    func playCalendar(endingOn date: Date, calendar: Calendar = DailyChallenge.calendar) -> PlayCalendar {
        PlayCalendar(plays: playsByDay ?? [:], endingOn: date, calendar: calendar)
    }

    func yearReview(on date: Date, calendar: Calendar = DailyChallenge.calendar) -> YearReview? {
        YearReview(plays: playsByMonth ?? [:], on: date, calendar: calendar)
    }

    func monthlyPlays(endingOn date: Date, calendar: Calendar = DailyChallenge.calendar) -> MonthlyPlays? {
        MonthlyPlays(plays: playsByMonth ?? [:], endingOn: date, calendar: calendar)
    }

    mutating func addPlay(on date: Date, calendar: Calendar = DailyChallenge.calendar) {
        playsByMonth = MonthlyPlays.adding(date, to: playsByMonth, days: playsByDay ?? [:], calendar: calendar)
        playsByDay = PlayCalendar.adding(date, to: playsByDay ?? [:], calendar: calendar)
        longestDayStreak = max(bestDayStreak, playCalendar(endingOn: date, calendar: calendar).streak)
    }

    var missionDays: Int {
        missionDayCount ?? 0
    }

    mutating func addMissionDay() {
        missionDayCount = missionDays + 1
    }

    var picks: Int {
        pickCount ?? 0
    }

    func hasCleared(_ pick: DailyPick) -> Bool {
        lastPickDay == pick.day
    }

    mutating func addPick(_ pick: DailyPick, clearedBy result: GameResult) -> Bool {
        guard pick.isCleared(by: result), !hasCleared(pick) else {
            return false
        }
        lastPickDay = pick.day
        pickCount = picks + 1
        return true
    }

    mutating func addMissions(_ count: Int) {
        missionCount = missions + max(count, 0)
    }

    mutating func add(_ score: InnerBeat) -> Bool {
        guard bestInnerBeat.map({ score.average < $0 }) ?? true else {
            return false
        }
        bestInnerBeat = score.average
        return true
    }

    mutating func addCourseClear() {
        courseCount = courseClears + 1
    }
}

struct PlayerStatsStore {
    private static let key = "player-stats"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> PlayerStats {
        guard let data = defaults.data(forKey: Self.key),
              let stats = try? JSONDecoder().decode(PlayerStats.self, from: data) else {
            return PlayerStats()
        }
        return stats
    }

    func save(_ stats: PlayerStats) {
        guard let data = try? JSONEncoder().encode(stats) else {
            return
        }
        defaults.set(data, forKey: Self.key)
    }
}
