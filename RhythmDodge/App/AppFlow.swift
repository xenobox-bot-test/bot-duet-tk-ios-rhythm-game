import Foundation
import Observation

@MainActor
@Observable
final class AppFlow {
    enum Screen {
        case select
        case playing(GameSession)
        case practice(Practice)
        case calibration(Calibration)
        case innerBeat(InnerBeatTest)
        case result(GameResult)
        case course(CourseRun)
        case duel(Duel)
    }

    private struct Selection {
        let song: Song
        let difficulty: Difficulty
        var dailyDate: Date?
        var isPastDaily = false
        var sectionStart: TimeInterval?
        var sectionEnd: TimeInterval?
        var rewoundTo: TimeInterval?
        var focusLane: Lane?
        var rate = 1.0
        var course: CourseRun?
        var duel: Duel?
        var target: FriendTarget?
        var computer: ComputerRival?
        var isDemo = false
        var noteSeed: UInt64?

        var followsPlayerRules: Bool {
            dailyDate == nil && duel == nil && !isDemo
        }

        var canShuffle: Bool {
            dailyDate == nil && course == nil && duel == nil && target == nil
                && (song.original != nil || Song.library.contains(song))
        }

        var isEndless: Bool {
            song.id == Endless.id
        }

        var openingTime: TimeInterval? {
            sectionStart.map { max($0, rewoundTo ?? $0) }
        }

        var fromTheTop: Selection {
            var selection = self
            selection.rewoundTo = nil
            return selection
        }

        var racesComputer: Bool {
            computer != nil && sectionStart == nil
        }

        var rule: DailyRule {
            dailyDate.map { DailyChallenge(date: $0).rule } ?? .plain
        }

        var streakDate: Date? {
            isPastDaily ? nil : dailyDate
        }

        var rules: GameRules {
            var rules = rule.rules
            rules.startingHealth = course?.health ?? rules.startingHealth
            return rules
        }

        var introDetail: String {
            if isDemo {
                return "\(difficulty.title) 시범 · 잘 보고 따라 해 보세요"
            }
            if let duel {
                return duel.introText
            }
            if let course {
                return course.introText
            }
            if isEndless {
                return "갈수록 어려워져요. 얼마나 버틸 수 있나요?"
            }
            if sectionStart != nil {
                let name = focusLane.map { "\($0.title) 레인 연습" } ?? "구간 연습"
                return "\(name) · \(rate.formatted(.percent.precision(.fractionLength(0)))) 속도"
            }
            if let computer {
                return computer.introText
            }
            let detail = rule.detail ?? "\(difficulty.title) · \(song.tempoText)"
            return noteSeed == nil ? detail : "\(detail) · 노트 섞음"
        }
    }

    private(set) var screen = Screen.select
    private(set) var previewedSong: Song?
    private(set) var progress: PlayerProgress
    private(set) var skin: PlayerSkin
    private(set) var tint = PlayerTint.white
    private(set) var stats: PlayerStats
    private(set) var isReminderDenied = false
    private(set) var pinnedSongIDs: Set<String>
    private(set) var recentWords: [String]
    private(set) var customSongIDs: [String]
    private(set) var customCourseName: String
    private(set) var duelNames: DuelNames
    private(set) var duelHistory: DuelHistory
    private(set) var duelLength: DuelLength
    private var memos: [String: String]

    private var chosenFilter = SongFilter.all

    var songOrder: SongOrder {
        didSet {
            selectionStore?.save(songOrder)
        }
    }

    private(set) var song: Song {
        didSet {
            selectionStore?.save(song)
        }
    }

    var difficulty: Difficulty {
        didSet {
            selectionStore?.save(difficulty)
        }
    }

    var settings: GameSettings {
        didSet {
            settingsStore.save(settings)
            currentSession?.apply(settings)
            if settings.remindsDaily != oldValue.remindsDaily || settings.reminderHour != oldValue.reminderHour {
                updateReminders()
            }
            if !settings.playsMusic {
                stopPreview()
            }
            if settings.hitSound != oldValue.hitSound {
                stopPreview()
                preview?.volume = settings.effectsVolume
                preview?.play(settings.hitSound)
            } else if settings.melody != oldValue.melody {
                stopPreview()
                select(song)
            } else if previewedSong != nil {
                preview?.volume = settings.musicVolume
            }
        }
    }

    @ObservationIgnored private var current: Selection?
    @ObservationIgnored private var isAutoPlaying = false
    @ObservationIgnored private var levels: [String: Int] = [:]
    @ObservationIgnored private var finishedSession: GameSession?
    @ObservationIgnored private var restTimer = RestTimer()
    @ObservationIgnored private var cleanStreak = CleanStreak()
    @ObservationIgnored private var attempts = 1
    @ObservationIgnored private var replayedResult: GameResult?
    @ObservationIgnored private var replayRate = 1.0
    @ObservationIgnored private let store: HighScoreStore
    @ObservationIgnored private let streaks: DailyStreakStore
    @ObservationIgnored private let settingsStore: SettingsStore
    @ObservationIgnored private let progressStore: PlayerProgressStore
    @ObservationIgnored private let statsStore: PlayerStatsStore
    @ObservationIgnored private let missionStore: DailyMissionStore
    @ObservationIgnored private let selectionStore: SelectionStore?
    @ObservationIgnored private let runStore: SavedRunStore?
    @ObservationIgnored private let friendRunStore: SavedRunStore?
    @ObservationIgnored private var savedRuns: [String: SavedRun] = [:]
    @ObservationIgnored private let reminders: ReminderCenter?
    @ObservationIgnored private let preview: SongPreview?
    @ObservationIgnored private var isChiming = false
    @ObservationIgnored private let makeFeedback: @MainActor (Song, GameSettings) -> GameFeedback?

    init(
        store: HighScoreStore = HighScoreStore(),
        streaks: DailyStreakStore = DailyStreakStore(),
        settingsStore: SettingsStore = SettingsStore(),
        progressStore: PlayerProgressStore = PlayerProgressStore(),
        statsStore: PlayerStatsStore = PlayerStatsStore(),
        missionStore: DailyMissionStore = DailyMissionStore(),
        selectionStore: SelectionStore? = nil,
        runStore: SavedRunStore? = nil,
        friendRunStore: SavedRunStore? = nil,
        reminders: ReminderCenter? = nil,
        preview: SongPreview? = nil,
        makeFeedback: @escaping @MainActor (Song, GameSettings) -> GameFeedback? = { _, _ in nil }
    ) {
        self.store = store
        self.streaks = streaks
        self.settingsStore = settingsStore
        self.progressStore = progressStore
        self.statsStore = statsStore
        self.missionStore = missionStore
        self.selectionStore = selectionStore
        self.runStore = runStore
        self.friendRunStore = friendRunStore
        song = selectionStore?.song ?? Song.library[0]
        difficulty = selectionStore?.difficulty ?? .normal
        pinnedSongIDs = selectionStore?.pinnedSongIDs ?? []
        recentWords = selectionStore?.recentWords ?? []
        customSongIDs = selectionStore?.customSongIDs ?? []
        customCourseName = selectionStore?.customCourseName ?? ""
        duelNames = selectionStore?.duelNames ?? DuelNames()
        duelHistory = selectionStore?.duelHistory ?? DuelHistory()
        duelLength = selectionStore?.duelLength ?? .two
        memos = selectionStore?.memos ?? [:]
        songOrder = selectionStore?.songOrder ?? .standard
        self.reminders = reminders
        self.preview = preview
        progress = progressStore.load()
        skin = progressStore.loadSkin()
        stats = statsStore.load()
        settings = settingsStore.load()
        self.makeFeedback = makeFeedback
        let savedTint = progressStore.loadTint()
        if savedTint.isUnlocked(by: achievements.count) {
            tint = savedTint
        }
        preview?.onInterruption = { [weak self] in
            self?.stopPreview()
        }
    }

    func select(_ song: Song) {
        self.song = song
        guard settings.playsMusic, previewedSong != song else {
            stopPreview()
            return
        }
        previewedSong = song
        preview?.volume = settings.musicVolume
        preview?.play(song.voiced(by: settings.melody))
    }

    var backdrop: Backdrop {
        settings.backdrop.resolved(for: current?.song)
    }

    var songFilter: SongFilter {
        get { chosenFilter == .untried && untriedSongs.isEmpty ? .all : chosenFilter }
        set { chosenFilter = newValue }
    }

    var songFilters: [SongFilter] {
        SongFilter.allCases.filter { $0 != .untried || !untriedSongs.isEmpty }
    }

    var untriedSongs: [Song] {
        NewSongs.untried(plays: { stats.plays(of: $0) }, clears: { rankOverview(for: $0).clears })
    }

    private var filteredSongs: [Song] {
        songFilter == .untried ? untriedSongs : Song.library.filter(songFilter.includes)
    }

    func selectRandom() {
        guard let song = filteredSongs.filter({ $0 != song }).randomElement() else {
            return
        }
        select(song)
    }

    var songs: [Song] {
        let sorted = songOrder.sorted(
            filteredSongs,
            isCleared: { isCleared($0) },
            level: { level(of: $0) },
            plays: { stats.plays(of: $0) },
            recent: stats.recentSongIDs,
            gap: { rankGap(for: $0)?.accuracy }
        )
        return sorted.filter { isPinned($0) } + sorted.filter { !isPinned($0) }
    }

    func rankGap(for song: Song) -> RankGap? {
        RankGap(rank: bestRank(for: song), bestAccuracy: stats.bestAccuracy(of: song, on: difficulty))
    }

    func isPinned(_ song: Song) -> Bool {
        pinnedSongIDs.contains(song.id)
    }

    func togglePin(_ chosen: Song? = nil) {
        pinnedSongIDs.formSymmetricDifference([(chosen ?? song).id])
        selectionStore?.save(pinnedSongIDs: pinnedSongIDs)
    }

    func actions(for song: Song) -> [SongAction] {
        SongAction.choices(
            isCleared: isCleared(song),
            isPinned: isPinned(song),
            hasBestRun: bestRun(of: song, difficulty) != nil,
            hasHardPart: hardestPart(of: song, difficulty) != nil
        )
    }

    func perform(_ action: SongAction, on chosen: Song) {
        switch action {
        case .start:
            song = chosen
            start()
        case .turbo:
            song = chosen
            startTurbo(chosen)
        case .race:
            song = chosen
            startRace()
        case .demo:
            song = chosen
            watchDemo()
        case .best:
            song = chosen
            watchBest(of: chosen, difficulty)
        case .hardPart:
            guard let part = hardestPart(of: chosen, difficulty) else {
                return
            }
            song = chosen
            practice(part.only)
        case .pin, .unpin:
            togglePin(chosen)
        }
    }

    func stopPreview() {
        guard previewedSong != nil || isChiming else {
            return
        }
        previewedSong = nil
        isChiming = false
        preview?.stop()
    }

    private func chime(_ rank: GameResult.Rank) {
        guard settings.playsEffects, let preview else {
            return
        }
        isChiming = true
        preview.volume = settings.effectsVolume
        preview.play(ResultChime(rank: rank))
    }

    func start(autoPlays: Bool = false) {
        play(Selection(song: song, difficulty: difficulty, target: rivalTarget), autoPlays: autoPlays)
    }

    func startRace(against rank: GameResult.Rank? = nil, autoPlays: Bool = false) {
        let computer = ComputerRival(song: song, difficulty: difficulty, rank: rank ?? bestRank(for: song) ?? .c)
        play(
            Selection(song: song, difficulty: difficulty, target: computer.target, computer: computer),
            autoPlays: autoPlays
        )
    }

    func race(on chosen: Song, against rank: GameResult.Rank) {
        song = chosen
        startRace(against: rank)
    }

    func raceStronger(autoPlays: Bool = false) {
        guard case .result(let result) = screen, let rank = result.strongerRival else {
            return
        }
        song = result.song
        difficulty = result.difficulty
        startRace(against: rank, autoPlays: autoPlays)
    }

    func rival(for song: Song, difficulty: Difficulty) -> Int? {
        selectionStore?.rival(for: song, difficulty: difficulty)
    }

    func memo(for song: Song) -> String? {
        memos[(song.original ?? song).id]
    }

    func save(memo text: String, for song: Song) {
        memos[(song.original ?? song).id] = SongMemo.cleaned(text)
        selectionStore?.save(memos: memos)
    }

    func save(rival score: Int?, for song: Song, difficulty: Difficulty) {
        selectionStore?.save(rival: score, for: song, difficulty: difficulty)
    }

    func rivalGap(for song: Song) -> Int? {
        rival(for: song, difficulty: difficulty)
            .map { $0 - best(for: song) }
            .flatMap { $0 > 0 ? $0 : nil }
    }

    private var rivalTarget: FriendTarget? {
        guard !settings.shufflesNotes, rivalGap(for: song) != nil else {
            return nil
        }
        return rival(for: song, difficulty: difficulty).map { FriendTarget(score: $0) }
    }

    func level(of song: Song) -> Int {
        let key = "\(song.id).\(difficulty.rawValue)"
        if let level = levels[key] {
            return level
        }
        let level = Chart(playing: song, difficulty: difficulty).level
        levels[key] = level
        return level
    }

    var turboSong: Song? {
        isCleared(song) ? song.turbo : nil
    }

    func turboRank(for song: Song) -> GameResult.Rank? {
        song.turbo.flatMap { bestRank(for: $0) }
    }

    func startTurbo(_ song: Song, autoPlays: Bool = false) {
        guard let turbo = song.turbo else {
            return
        }
        play(Selection(song: turbo, difficulty: difficulty), autoPlays: autoPlays)
    }

    func watchDemo() {
        play(Selection(song: song, difficulty: difficulty, isDemo: true), autoPlays: true)
    }

    func startDaily(on date: Date = .now, autoPlays: Bool = false) {
        let daily = DailyChallenge(date: date)
        store.forgetDailies(except: daily.song)
        play(
            Selection(song: daily.song, difficulty: daily.difficulty, dailyDate: date),
            autoPlays: autoPlays
        )
    }

    func dailyMonths(on date: Date) -> [MonthlyRecord] {
        streaks.months(endingOn: date)
    }

    func pastDailies(on date: Date) -> [PastDaily] {
        PastDaily.recent(before: date, marks: streaks.recentDays(endingOn: date))
    }

    func start(_ past: PastDaily, autoPlays: Bool = false) {
        play(
            Selection(
                song: past.song,
                difficulty: past.challenge.difficulty,
                dailyDate: past.date,
                isPastDaily: true
            ),
            autoPlays: autoPlays
        )
    }

    var pinnedCourse: Course? {
        PinnedCourse.course(of: pinnedSongIDs)
    }

    var weakCourse: Course? {
        WeakCourse.course(on: difficulty) { stats.averageAccuracy(of: $0, on: difficulty) }
    }

    func timeCourse(minutes: Int, seed: UInt64 = .random(in: .min ... .max)) -> Course {
        TimeCourse.course(minutes: minutes, recent: Array(stats.recentSongIDs.prefix(3)), seed: seed)
    }

    func start(_ course: Course, autoPlays: Bool = false) {
        if course.id.hasPrefix(WeeklyCourse.idPrefix) {
            store.forgetWeeklies(except: course)
        }
        let run = CourseRun(course: course, difficulty: difficulty)
        guard let song = run.nextSong else {
            return
        }
        play(Selection(song: song, difficulty: difficulty, course: run), autoPlays: autoPlays)
    }

    func startDuel(autoPlays: Bool = false) {
        playTurn(of: Duel(song: song, difficulty: difficulty, names: duelNames, length: duelLength), autoPlays: autoPlays)
    }

    func nameDuelist(_ player: Int, _ text: String) {
        guard case .duel(var duel) = screen else {
            return
        }
        duelNames.name(player, text)
        selectionStore?.save(duelNames)
        duel.names = duelNames
        screen = .duel(duel)
    }

    func setDuel(_ length: DuelLength) {
        guard case .duel(var duel) = screen, duel.canChangeLength else {
            return
        }
        duelLength = length
        selectionStore?.save(length)
        duel.change(length)
        screen = .duel(duel)
    }

    var isDueling: Bool {
        current?.duel != nil
    }

    func continueDuel(boostingLoser: Bool = false, autoPlays: Bool = false) {
        guard case .duel(let duel) = screen else {
            return
        }
        playTurn(of: duel.isFinished ? duel.rematch(boostingLoser: boostingLoser) : duel, autoPlays: autoPlays)
    }

    private func playTurn(of duel: Duel, autoPlays: Bool) {
        play(
            Selection(song: duel.song, difficulty: duel.difficulty, duel: duel, target: duel.target),
            autoPlays: autoPlays
        )
    }

    func makeCustomCourse(of songIDs: [String], name: String = "") {
        customCourseName = name
        selectionStore?.save(customCourseName: name)
        customSongIDs = songIDs
        selectionStore?.save(customSongIDs: songIDs)
    }

    func startEndless(seed: UInt64 = .random(in: .min ... .max), autoPlays: Bool = false) {
        play(Selection(song: Endless.song(seed: seed), difficulty: .master), autoPlays: autoPlays)
    }

    func open(_ shortcut: GameShortcut, on date: Date = .now) {
        switch shortcut {
        case .daily: startDaily(on: date)
        case .endless: startEndless()
        case .lastSong: start()
        case .timeCourse(let minutes): start(timeCourse(minutes: minutes))
        case .weeklyCourse: start(WeeklyCourse(date: date).course)
        case .pick:
            song = DailyPick(date: date).song
            start()
        }
    }

    func continueCourse() {
        guard case .course(let run) = screen, run.canContinue else {
            return
        }
        let next = run.continued()
        guard let song = next.nextSong else {
            return
        }
        play(Selection(song: song, difficulty: next.difficulty, course: next), autoPlays: false)
    }

    func bestRun(of song: Song, _ difficulty: Difficulty) -> SavedRun? {
        guard let run = savedRun(of: song, difficulty),
              run.score == store.best(for: song, difficulty: difficulty) else {
            return nil
        }
        return run
    }

    func hasRecords(of song: Song) -> Bool {
        store.hasRecords(of: song)
    }

    func forgetRecords(of song: Song) {
        store.forget(song)
        runStore?.forget(song)
        savedRuns = [:]
    }

    private func savedRun(of song: Song, _ difficulty: Difficulty) -> SavedRun? {
        let key = "\(song.id)-\(difficulty.rawValue)"
        if let known = savedRuns[key] {
            return known
        }
        let run = runStore?.run(of: song, difficulty)
        savedRuns[key] = run
        return run
    }

    private func ghost(for selection: Selection) -> GhostPath? {
        if let computer = selection.computer {
            return computer.ghost(isMirrored: settings.mirrorsLanes)
        }
        guard settings.showsGhost, selection.noteSeed == nil else {
            return nil
        }
        if let run = friendRun(of: selection.song, selection.difficulty) {
            return GhostPath(
                run: run,
                isMirrored: settings.mirrorsLanes,
                friendPace: run.pace(of: selection.song, selection.difficulty)
            )
        }
        guard let run = bestRun(of: selection.song, selection.difficulty), run.noteSeed == nil else {
            return nil
        }
        return GhostPath(run: run, isMirrored: settings.mirrorsLanes)
    }

    private func friendRun(of song: Song, _ difficulty: Difficulty) -> SavedRun? {
        guard let run = friendRunStore?.run(of: song, difficulty),
              run.score == rival(for: song, difficulty: difficulty),
              run.score > store.best(for: song, difficulty: difficulty) else {
            return nil
        }
        return run
    }

    func sharedRun(of song: Song, _ difficulty: Difficulty) -> SharedRun? {
        bestRun(of: song, difficulty).flatMap { SharedRun(run: $0, song: song, difficulty: difficulty) }
    }

    func addFriendRun(from data: Data) -> SharedRun? {
        guard let shared = SharedRun(data: data), let song = shared.song else {
            return nil
        }
        friendRunStore?.save(shared.run, of: song, shared.difficulty)
        save(rival: shared.run.score, for: song, difficulty: shared.difficulty)
        settings.showsGhost = true
        return shared
    }

    func watchBest(of song: Song, _ difficulty: Difficulty) {
        guard let run = bestRun(of: song, difficulty) else {
            return
        }
        stopCurrentGame()
        replayedResult = nil
        finishedSession = nil
        isAutoPlaying = false
        current = Selection(song: song, difficulty: difficulty)
        screen = .playing(
            GameSession(
                chart: run.chart(of: song, difficulty),
                feedback: makeFeedback(song.voiced(by: settings.melody), settings),
                window: run.rules.window,
                inputOffset: run.inputOffset,
                hue: song.hue,
                intro: GameSession.Intro(title: song.title, detail: "\(difficulty.title) 최고 기록 다시 보기"),
                rules: run.rules,
                watching: .best,
                replayedInputs: run.inputs
            )
        )
    }

    func restart() {
        if case .playing(let session) = screen, session.watching == .best, let current {
            watchBest(of: current.song, current.difficulty)
            return
        }
        guard replayedResult == nil else {
            leaveGame()
            watchReplay()
            return
        }
        if let course = current?.course {
            start(course.course)
        } else if current?.isEndless == true {
            startEndless()
        } else if let current {
            play(current.fromTheTop, autoPlays: current.isDemo)
        } else {
            start()
        }
    }

    func startSection(at rate: Double = 1) {
        guard case .result(let result) = screen, let start = result.sectionStart, var section = current else {
            return
        }
        section.sectionStart = start
        section.rewoundTo = nil
        section.rate = rate
        play(section, autoPlays: false)
    }

    private func rewind(_ session: GameSession?) {
        guard let session, currentSession === session, let current, let start = current.sectionStart else {
            return
        }
        var again = current
        again.rewoundTo = max(session.time * current.rate - PracticePart.rewindSeconds, start)
        play(again, autoPlays: false, attempt: attempts)
    }

    func mistakes(in song: Song, _ difficulty: Difficulty) -> MistakeMap? {
        store.mistakes(in: song, difficulty: difficulty)
    }

    func hardestPart(of song: Song, _ difficulty: Difficulty) -> PracticePart? {
        mistakes(in: song, difficulty)?.hardestPart.map {
            PracticePart(song: song, difficulty: difficulty, index: $0)
        }
    }

    func practice(_ part: PracticePart) {
        var section = Selection(song: part.song, difficulty: part.difficulty)
        section.sectionStart = part.start
        section.sectionEnd = part.end
        section.rate = part.rate
        play(section, autoPlays: false)
    }

    func repeatPart() {
        settings.repeatsPart = true
        restart()
    }

    func practiceWeakLane() {
        guard case .result(let result) = screen, let lane = result.practiceLane, var practice = current else {
            return
        }
        practice.sectionStart = 0
        practice.sectionEnd = nil
        practice.rewoundTo = nil
        practice.focusLane = lane
        play(practice, autoPlays: false)
    }

    func practiceFromHere() {
        guard case .playing(let session) = screen, let start = session.practiceStart, var section = current else {
            return
        }
        section.sectionStart = start
        section.rewoundTo = nil
        section.course = nil
        section.isDemo = false
        play(section, autoPlays: false)
    }

    func startWholeSong() {
        current?.sectionStart = nil
        current?.sectionEnd = nil
        current?.focusLane = nil
        current?.rate = 1
        restart()
    }

    var level: PlayerLevel {
        PlayerLevel(stats: stats)
    }

    var playerTitle: PlayerTitle {
        PlayerTitle(level: level, achievements: achievements, chosen: settings.chosenTitle)
    }

    var achievements: [Achievement] {
        Achievement.earned(with: stats, progress)
    }

    var isNewcomer: Bool {
        progress.clears == 0
    }

    var nextSong: Song {
        guard let current else {
            return song
        }
        let played = current.song.original ?? current.song
        guard let index = songs.firstIndex(of: played) else {
            return Song.library.contains(played) ? songs.first ?? song : song
        }
        if songOrder == .unfinished, songFilter == .all,
           let next = SongOrder.nextUnfinished(after: played, in: Song.library, isCleared: { isCleared($0) }) {
            return next
        }
        return songs[(index + 1) % songs.count]
    }

    func startNextSong() {
        song = nextSong
        start()
    }

    func startWordSong(_ song: Song, target: FriendTarget? = nil, autoPlays: Bool = false) {
        remember(word: song.title)
        play(Selection(song: song, difficulty: difficulty, target: target), autoPlays: autoPlays)
    }

    func startWordDuel(_ song: Song, autoPlays: Bool = false) {
        remember(word: song.title)
        playTurn(of: Duel(song: song, difficulty: difficulty, names: duelNames, length: duelLength), autoPlays: autoPlays)
    }

    private func remember(word: String) {
        recentWords = WordSong.adding(word, to: recentWords)
        selectionStore?.save(recentWords: recentWords)
    }

    func startAlone(_ song: Song) {
        self.song = song
        start()
    }

    func startCurrentSong(on difficulty: Difficulty) {
        song = current?.song ?? song
        self.difficulty = difficulty
        start()
    }

    func startDemo(_ song: Song) {
        self.song = song
        start(autoPlays: true)
    }

    func choose(_ skin: PlayerSkin) {
        guard skin.isUnlocked(by: progress) else {
            return
        }
        self.skin = skin
        progressStore.save(skin)
    }

    func choose(_ tint: PlayerTint) {
        guard tint.isUnlocked(by: achievements.count) else {
            return
        }
        self.tint = tint
        progressStore.save(tint)
    }

    func practiceHardestObstacle(autoPlays: Bool = false) {
        guard case .result(let result) = screen, let trouble = result.practiceObstacle else {
            return
        }
        startPractice(of: trouble.guide, returnsTo: result.song, autoPlays: autoPlays)
    }

    func startPractice(of guide: NoteGuide? = nil, returnsTo: Song? = nil, autoPlays: Bool = false) {
        stopCurrentGame()
        let song = Song.library[0]
        screen = .practice(
            Practice(guide: guide, returnsTo: returnsTo) { [unowned self] chart in
                self.makeSession(chart: chart, song: song, autoPlays: autoPlays)
            }
        )
    }

    func startCalibration(autoPlays: Bool = false) {
        stopCurrentGame()
        let song = Song.library[0]
        screen = .calibration(
            Calibration(song: song) { [unowned self] chart, window in
                self.makeSession(
                    chart: chart,
                    song: song,
                    autoPlays: autoPlays,
                    neverFails: true,
                    window: window,
                    inputOffset: 0
                )
            }
        )
    }

    func startInnerBeat() {
        stopCurrentGame()
        let song = Song.library[0]
        screen = .innerBeat(
            InnerBeatTest { [unowned self] in
                self.makeSession(
                    chart: InnerBeat.chart(for: song),
                    song: song,
                    autoPlays: false,
                    neverFails: true,
                    window: Calibration.window,
                    silentFrom: InnerBeat.silentStart(for: song)
                )
            } onScore: { [unowned self] score in
                let isBest = self.stats.add(score)
                self.statsStore.save(self.stats)
                return isBest
            }
        )
    }

    func adapt(to output: AudioOutput) {
        if settings.audioOutput != output {
            settings.use(output)
        }
    }

    func applyCalibration() {
        guard case .calibration(let calibration) = screen, case .measured(let offset) = calibration.outcome else {
            return
        }
        settings.setInputOffset(milliseconds: offset)
        showSelection()
    }

    func startFirstSong() {
        song = Song.library[0]
        difficulty = .easy
        start()
    }

    func finish(cleared: Bool, on date: Date = .now) {
        guard case .playing(let session) = screen, let current else {
            return
        }
        guard session.watching == nil else {
            leaveGame()
            return
        }
        finishedSession = session
        var result = GameResult(
            song: current.song,
            difficulty: current.difficulty,
            cleared: cleared,
            board: session.board,
            progress: session.reachedProgress,
            pace: session.pace
        )
        result.restMinutes = restTimer.add(seconds: session.time - session.startTime, endingAt: date)
        if !session.neverFails {
            result.challenges = challenges(in: session, current)
        }
        if var duel = current.duel {
            result.isUnranked = true
            duel.add(result)
            if let winner = duel.winner, let selectionStore {
                duelHistory.add(winner: winner, names: duel.names)
                selectionStore.save(duelHistory)
            }
            screen = .duel(duel)
            if duel.isFinished {
                chime(duel.champion == nil ? .b : .s)
            }
            return
        }
        if let start = current.sectionStart {
            result.isUnranked = true
            result.isSection = true
            result.sectionStart = start
            result.sectionRate = current.rate
            if current.rewoundTo == nil {
                cleanStreak.add(
                    session.board,
                    on: CleanStreak.Part(
                        song: current.song.id,
                        difficulty: current.difficulty,
                        start: start,
                        end: current.sectionEnd,
                        lane: current.focusLane,
                        rate: current.rate
                    )
                )
            } else {
                cleanStreak = CleanStreak()
            }
            result.isChosenPart = current.sectionEnd != nil
            result.cleanRuns = cleanStreak.count
            if repeats(current), !cleanStreak.isDone {
                play(current.fromTheTop, autoPlays: false, attempt: attempts + 1)
                return
            }
            show(result)
            return
        }
        if current.isEndless {
            result.survivedSeconds = Int(session.time)
        } else if !cleared {
            result.sectionStart = session.chart.sectionStart(before: session.time)
        }
        if !current.isEndless, !isAutoPlaying, current.noteSeed == nil {
            store.addMistakes(at: session.mistakes, in: current.song, difficulty: current.difficulty)
        }
        if let computer = current.computer {
            result.target = session.target
            result.strongerRival = cleared ? computer.stronger(after: session.board.score) : nil
            result.beatsComputer = cleared && session.board.score > computer.run.score
        }
        let before = (stats: stats, progress: progress)
        guard !session.neverFails else {
            result.isUnranked = true
            recordStats(&result, seconds: session.time, on: date)
            markAchievements(in: &result, since: before)
            show(result)
            return
        }
        if let seconds = result.survivedSeconds {
            result.place = store.addEndlessRun(seconds: seconds, on: date)
            result.topRuns = store.topEndlessRuns
            result.isNewRecord = store.recordEndless(seconds: seconds)
            result.bestSeconds = store.bestEndlessSeconds
            recordStats(&result, seconds: session.time, on: date)
            markAchievements(in: &result, since: before)
            show(result)
            return
        }
        result.target = session.target
        result.previousPercent = store.farthestPercent(for: current.song, difficulty: current.difficulty)
        result.previousBest = store.best(for: current.song, difficulty: current.difficulty)
        result.previousPace = store.pace(for: current.song, difficulty: current.difficulty)
        result.isFirstClear = cleared && store.bestRank(for: current.song, difficulty: current.difficulty) == nil
        result.place = store.addRun(result, on: date)
        result.topRuns = store.topRuns(for: current.song, difficulty: current.difficulty)
        result.isNewRecord = store.record(result)
        if result.isNewRecord, let run = session.savedRun(
            isMirrored: settings.mirrorsLanes,
            speed: settings.noteSpeed,
            noteSeed: current.noteSeed
        ) {
            runStore?.save(run, of: current.song, current.difficulty)
            savedRuns["\(current.song.id)-\(current.difficulty.rawValue)"] = nil
        }
        result.best = store.best(for: current.song, difficulty: current.difficulty)
        if cleared, let date = current.streakDate {
            streaks.recordClear(on: date)
            refreshReminders()
        }
        recordStats(&result, seconds: session.time, on: date)
        result.computerRecord = result.beatsComputer == nil ? nil : stats.computerRecord
        result.unlockedSkins = recordProgress(result, dailyDate: current.streakDate)
        markAchievements(in: &result, since: before)
        show(result)
    }

    private func challenges(in session: GameSession, _ selection: Selection) -> [PlayChallenge] {
        PlayChallenge.allCases.filter { challenge in
            switch challenge {
            case .hidden: session.rules.hidesNotes && selection.followsPlayerRules
            case .shuffled: selection.noteSeed != nil
            case .oneMistake: session.rules.endsOnMistake
            case .strict: session.rules.isStrict
            }
        }
    }

    private func show(_ result: GameResult) {
        guard var run = current?.course else {
            if let current, retriesAtOnce(after: result) {
                play(current, autoPlays: false, attempt: attempts + 1)
                return
            }
            screen = .result(result)
            chime(result.rank)
            return
        }
        run.add(result)
        if let song = run.nextSong {
            play(Selection(song: song, difficulty: run.difficulty, course: run), autoPlays: isAutoPlaying)
            return
        }
        run.isNewRecord = store.record(run)
        if run.countsAsClear {
            let earned = achievements
            stats.addCourseClear()
            statsStore.save(stats)
            run.courseAchievements = achievements.filter { !earned.contains($0) }
        }
        run.best = store.best(for: run.course, difficulty: run.difficulty)
        screen = .course(run)
        chime(run.isCleared ? .s : .failed)
    }

    private func retriesAtOnce(after result: GameResult) -> Bool {
        settings.retriesAtOnce
            && !isAutoPlaying
            && !result.cleared
            && !result.hasNews
            && result.survivedSeconds == nil
            && result.challenges.contains(.oneMistake)
    }

    var canReplay: Bool {
        finishedSession?.inputs.isEmpty == false
    }

    func watchReplay() {
        guard case .result(let result) = screen,
              let replay = makeReplay(from: 0, introDetail: "내 플레이 다시 보기") else {
            return
        }
        stopPreview()
        replayedResult = result
        screen = .playing(replay)
    }

    func skipToNextMistake() {
        guard replayedResult != nil, case .playing(let session) = screen, let start = session.nextMistakeStart else {
            return
        }
        stopCurrentGame()
        guard let replay = makeReplay(from: start) else {
            return
        }
        screen = .playing(replay)
    }

    func toggleSlowView() {
        guard case .playing(let session) = screen else {
            return
        }
        keepWatching(session, at: session.viewRate == 1 ? GameSession.slowViewRate : 1, from: session.time)
    }

    func stepBack() {
        guard case .playing(let session) = screen else {
            return
        }
        keepWatching(session, at: session.viewRate, from: session.time - GameSession.stepBackSeconds)
    }

    private func keepWatching(_ session: GameSession, at rate: Double, from time: TimeInterval) {
        guard session.watching != nil, session.phase == .playing, let current else {
            return
        }
        stopCurrentGame()
        let feedback = replayFeedback(for: current, at: rate)
        guard let continued = session.continued(at: rate, from: time, feedback: feedback) else {
            return
        }
        replayRate = rate
        screen = .playing(continued)
    }

    private func makeReplay(from time: TimeInterval, introDetail: String? = nil) -> GameSession? {
        guard let finishedSession, let current else {
            return nil
        }
        return finishedSession.makeReplay(
            from: time,
            rate: replayRate,
            intro: introDetail.map { GameSession.Intro(title: current.song.title, detail: $0) },
            feedback: replayFeedback(for: current, at: replayRate)
        )
    }

    private func replayFeedback(for selection: Selection, at rate: Double) -> GameFeedback? {
        makeFeedback(selection.song.played(at: selection.rate * rate).voiced(by: settings.melody), settings)
    }

    func leaveGame() {
        guard let result = replayedResult else {
            showSelection()
            return
        }
        stopCurrentGame()
        replayedResult = nil
        screen = .result(result)
    }

    func showSelection() {
        stopCurrentGame()
        replayedResult = nil
        finishedSession = nil
        screen = .select
    }

    var bestEndlessText: String? {
        let seconds = store.bestEndlessSeconds
        return seconds > 0 ? Endless.timeText(seconds) : nil
    }

    func best(for course: Course) -> Int {
        store.best(for: course, difficulty: difficulty)
    }

    func best(for song: Song) -> Int {
        store.best(for: song, difficulty: difficulty)
    }

    func comboBadge(for song: Song) -> ComboBadge? {
        store.comboBadge(for: song, difficulty: difficulty)
    }

    func bestRank(for song: Song) -> GameResult.Rank? {
        store.bestRank(for: song, difficulty: difficulty)
    }

    private func isCleared(_ song: Song) -> Bool {
        bestRank(for: song) != nil
    }

    func rankOverview(for song: Song) -> RankOverview {
        store.rankOverview(for: song)
    }

    var songRecords: [SongRecord] {
        Song.library.map { store.songRecord(for: $0) }
    }

    var clearProgressText: String {
        RankOverview.progressText(for: Song.library.map { store.rankOverview(for: $0) })
    }

    var nextGoal: NextGoal? {
        guard !isNewcomer else {
            return nil
        }
        return NextGoal.pick(from: songs.map { song in
            NextGoal.Candidate(song: song, rank: bestRank(for: song), farthestPercent: farthestPercent(for: song))
        })
    }

    func farthestPercent(for song: Song) -> Int? {
        bestRank(for: song) == nil ? store.farthestPercent(for: song, difficulty: difficulty) : nil
    }

    func resetReminders(now: Date = .now) {
        reminders?.replace(with: [])
        refreshReminders(now: now)
    }

    func refreshReminders(now: Date = .now) {
        guard settings.remindsDaily else {
            return
        }
        reminders?.replace(
            with: DailyReminder.dates(
                after: now,
                hour: settings.reminderHour,
                skipsToday: streaks.isCleared(on: now)
            )
        )
    }

    func dailyStatus(on date: Date) -> DailyStatus {
        let daily = DailyChallenge(date: date)
        return DailyStatus(
            challenge: daily,
            best: store.best(for: daily.song, difficulty: daily.difficulty),
            isCleared: streaks.isCleared(on: date),
            streak: streaks.streak(on: date),
            week: streaks.recentDays(endingOn: date).map(\.isCleared),
            keepers: streaks.keepers,
            isKept: streaks.isKept(on: date)
        )
    }

    var newSongIDs: Set<String> {
        NewSongs.ids(plays: { stats.plays(of: $0) }, clears: { rankOverview(for: $0).clears })
    }

    func isPick(_ song: Song, on date: Date = .now) -> Bool {
        let pick = DailyPick(date: date)
        return pick.song.id == song.id && !stats.hasCleared(pick)
    }

    func weeklyGoalText(on date: Date) -> String? {
        settings.weeklyGoal.text(for: stats.playCalendar(endingOn: date))
    }

    func missions(on date: Date) -> [MissionStatus] {
        missionStore.statuses(on: date, with: stats)
    }

    private func updateReminders() {
        guard let reminders else {
            return
        }
        guard settings.remindsDaily else {
            reminders.replace(with: [])
            return
        }
        Task {
            if await reminders.requestPermission() {
                isReminderDenied = false
                refreshReminders()
            } else {
                isReminderDenied = true
                settings.remindsDaily = false
            }
        }
    }

    private func markAchievements(
        in result: inout GameResult,
        since before: (stats: PlayerStats, progress: PlayerProgress)
    ) {
        let earned = Achievement.earned(with: before.stats, before.progress)
        result.newAchievements = achievements.filter { !earned.contains($0) }
        result.closeAchievement = Achievement.closest(before: before, after: (stats: stats, progress: progress))
    }

    private func recordStats(_ result: inout GameResult, seconds: TimeInterval, on date: Date) {
        missionStore.begin(on: date, with: stats)
        let finished = Set(missions(on: date).filter(\.isDone).map(\.mission))
        let before = level
        result.usualAccuracy = stats.usualAccuracy
        result.previousCombo = stats.bestCombo
        stats.add(result, seconds: seconds)
        result.songPlays = stats.plays(of: result.song.original ?? result.song)
        let earlier = stats.playCalendar(endingOn: date)
        stats.addPlay(on: date)
        let page = stats.playCalendar(endingOn: date)
        result.dayStreakText = earlier.hasPlayedToday ? nil : page.streakText
        stats.remember(result, on: date)
        result.holiday = Holiday(date: date)
        result.reachesWeeklyGoal = !settings.weeklyGoal.isReached(in: earlier)
            && settings.weeklyGoal.isReached(in: page)
        result.clearsPick = stats.addPick(DailyPick(date: date), clearedBy: result)
        result.finishedMissions = missions(on: date).filter(\.isDone).map(\.mission).filter { !finished.contains($0) }
        result.nextMission = MissionStatus.nearest(in: missions(on: date))
        stats.addMissions(result.finishedMissions.count)
        if !result.finishedMissions.isEmpty, missions(on: date).allSatisfy(\.isDone) {
            result.finishesAllMissions = true
            stats.addMissionDay()
        }
        statsStore.save(stats)
        result.newLevel = level.number > before.number ? level : nil
    }

    private func recordProgress(_ result: GameResult, dailyDate: Date?) -> [PlayerSkin] {
        guard result.cleared else {
            return []
        }
        let before = progress
        progress.clears += 1
        progress.topRanks += result.rank == .s ? 1 : 0
        if let dailyDate {
            progress.bestStreak = max(progress.bestStreak, streaks.streak(on: dailyDate))
        }
        progressStore.save(progress)
        return PlayerSkin.allCases.filter { !$0.isUnlocked(by: before) && $0.isUnlocked(by: progress) }
    }

    private func play(_ chosen: Selection, autoPlays: Bool, attempt: Int = 1) {
        stopCurrentGame()
        attempts = attempt
        var selection = chosen
        if selection.sectionStart == nil {
            selection.noteSeed = settings.shufflesNotes && selection.canShuffle ? UInt64.random(in: .min ... .max) : nil
        }
        replayedResult = nil
        replayRate = 1
        finishedSession = nil
        current = selection
        isAutoPlaying = autoPlays
        let original = selection.isEndless
            ? Endless.chart(for: selection.song)
            : Chart(playing: selection.song, difficulty: selection.difficulty, noteSeed: selection.noteSeed)
        let placed = settings.mirrorsLanes ? original.mirrored() : original
        let whole = (selection.focusLane.map(placed.focused) ?? placed).paced(by: settings.noteSpeed)
        let chart = (selection.openingTime.map { whole.section(from: $0, to: selection.sectionEnd) } ?? whole).played(at: selection.rate)
        let isUnranked = settings.neverFails || selection.sectionStart != nil || selection.isDemo
            || selection.duel != nil
        let best = isUnranked ? 0 : store.best(for: selection.song, difficulty: selection.difficulty)
        var rules = selection.rules
        rules.endsOnMistake = settings.endsOnMistake && !isUnranked
        rules.hidesNotes = rules.hidesNotes || settings.hidesNotes && selection.followsPlayerRules
        rules.isStrict = settings.judgesStrictly && selection.followsPlayerRules
        rules.savesFever = settings.savesFever && selection.followsPlayerRules && !autoPlays
        let session = makeSession(
            chart: chart,
            song: selection.song.played(at: selection.rate),
            autoPlays: autoPlays,
            best: best,
            bestCombo: isUnranked || autoPlays ? nil : stats.bestCombo,
            rival: best > 0 ? store.pace(for: selection.song, difficulty: selection.difficulty) : nil,
            intro: selection.rewoundTo != nil ? nil : GameSession.Intro(
                title: selection.song.title,
                detail: introDetail(for: selection, rules),
                hint: selection.isDemo || selection.duel != nil ? nil : nextHint(for: chart),
                memo: selection.isDemo || selection.duel != nil ? nil : memo(for: selection.song),
                hasFinale: selection.sectionStart == nil
            ),
            neverFails: isUnranked,
            startTime: selection.openingTime.map { max($0 / selection.rate - chart.approachTime, 0) } ?? 0,
            window: rules.window,
            rules: rules,
            endlessBest: selection.isEndless ? (isUnranked ? 0 : store.bestEndlessSeconds) : nil,
            target: isUnranked && selection.duel == nil && !selection.racesComputer ? nil : selection.target,
            watching: selection.isDemo ? .demo : nil,
            reachedBefore: isUnranked || selection.isEndless ? nil : reachedBefore(in: selection),
            ghost: !selection.racesComputer && (isUnranked || autoPlays) ? nil : ghost(for: selection)
        )
        if settings.rewindsOnMistake, selection.sectionStart != nil, !autoPlays {
            session.onMistake = { [weak self, weak session] in
                self?.rewind(session)
            }
        }
        screen = .playing(session)
    }

    private func repeats(_ selection: Selection) -> Bool {
        settings.repeatsPart && selection.sectionEnd != nil
    }

    private func introDetail(for selection: Selection, _ rules: GameRules) -> String {
        if rules.endsOnMistake {
            return oneMistakeText
        }
        return repeats(selection)
            ? CleanStreak.repeatText(attempt: attempts, count: cleanStreak.count)
            : selection.introDetail
    }

    private var oneMistakeText: String {
        attempts > 1 ? "\(attempts)번째 도전 · 한 번 틀리면 끝!" : "한 번 틀리면 끝! 풀콤보에 도전해요"
    }

    private func nextHint(for chart: Chart) -> String? {
        guard let selectionStore, let hint = FirstHint.next(for: chart, shown: selectionStore.shownHints) else {
            return nil
        }
        selectionStore.addShown(hint)
        return hint.text
    }

    private func reachedBefore(in selection: Selection) -> Double? {
        guard store.bestRank(for: selection.song, difficulty: selection.difficulty) == nil else {
            return nil
        }
        return store.farthestPercent(for: selection.song, difficulty: selection.difficulty).map { Double($0) / 100 }
    }

    private func makeSession(
        chart: Chart,
        song: Song,
        autoPlays: Bool,
        best: Int = 0,
        bestCombo: Int? = nil,
        rival: ScorePace? = nil,
        intro: GameSession.Intro? = nil,
        neverFails: Bool? = nil,
        startTime: TimeInterval = 0,
        window: JudgementWindow = .standard,
        inputOffset: TimeInterval? = nil,
        rules: GameRules = GameRules(),
        endlessBest: Int? = nil,
        target: FriendTarget? = nil,
        watching: Watching? = nil,
        reachedBefore: Double? = nil,
        ghost: GhostPath? = nil,
        silentFrom: TimeInterval? = nil
    ) -> GameSession {
        GameSession(
            chart: chart,
            feedback: makeFeedback(song.voiced(by: settings.melody), settings),
            window: window,
            inputOffset: inputOffset ?? settings.inputOffset,
            autoPlays: autoPlays,
            neverFails: neverFails ?? settings.neverFails,
            hue: song.hue,
            best: best,
            bestCombo: bestCombo,
            rival: rival,
            intro: intro,
            startTime: startTime,
            rules: rules,
            endlessBest: endlessBest,
            target: target,
            watching: watching,
            reachedBefore: reachedBefore,
            ghost: ghost,
            silentFrom: silentFrom
        )
    }

    var keepsScreenOn: Bool {
        currentSession?.state.keepsScreenOn ?? false
    }

    private func stopCurrentGame() {
        stopPreview()
        currentSession?.stop()
    }

    private var currentSession: GameSession? {
        switch screen {
        case .playing(let session): session
        case .practice(let practice): practice.session
        case .calibration(let calibration): calibration.session
        case .innerBeat(let test): test.session
        case .select, .result, .course, .duel: nil
        }
    }
}
