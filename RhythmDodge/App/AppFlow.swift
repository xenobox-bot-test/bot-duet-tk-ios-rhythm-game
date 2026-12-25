import Foundation
import Observation

@MainActor
@Observable
final class AppFlow {
    enum Screen {
        case select
        case playing(GameSession)
        case practice(Practice)
        case result(GameResult)
    }

    private struct Selection {
        let song: Song
        let difficulty: Difficulty
        var dailyDate: Date?
    }

    private(set) var screen = Screen.select
    var song = Song.library[0]
    var difficulty = Difficulty.normal

    var settings: GameSettings {
        didSet {
            settingsStore.save(settings)
        }
    }

    @ObservationIgnored private var current: Selection?
    @ObservationIgnored private let store: HighScoreStore
    @ObservationIgnored private let streaks: DailyStreakStore
    @ObservationIgnored private let settingsStore: SettingsStore
    @ObservationIgnored private let makeFeedback: @MainActor (Song, GameSettings) -> GameFeedback?

    init(
        store: HighScoreStore = HighScoreStore(),
        streaks: DailyStreakStore = DailyStreakStore(),
        settingsStore: SettingsStore = SettingsStore(),
        makeFeedback: @escaping @MainActor (Song, GameSettings) -> GameFeedback? = { _, _ in nil }
    ) {
        self.store = store
        self.streaks = streaks
        self.settingsStore = settingsStore
        settings = settingsStore.load()
        self.makeFeedback = makeFeedback
    }

    func start(autoPlays: Bool = false) {
        play(Selection(song: song, difficulty: difficulty), autoPlays: autoPlays)
    }

    func startDaily(on date: Date = .now, autoPlays: Bool = false) {
        let daily = DailyChallenge(date: date)
        play(
            Selection(song: daily.song, difficulty: daily.difficulty, dailyDate: date),
            autoPlays: autoPlays
        )
    }

    func restart() {
        if let current {
            play(current, autoPlays: false)
        } else {
            start()
        }
    }

    func startPractice(autoPlays: Bool = false) {
        stopCurrentGame()
        let song = Song.library[0]
        screen = .practice(
            Practice { [unowned self] chart in
                self.makeSession(chart: chart, song: song, autoPlays: autoPlays)
            }
        )
    }

    func startFirstSong() {
        song = Song.library[0]
        difficulty = .easy
        start()
    }

    func finish(cleared: Bool) {
        guard case .playing(let session) = screen, let current else {
            return
        }
        var result = GameResult(
            song: current.song,
            difficulty: current.difficulty,
            cleared: cleared,
            board: session.board
        )
        result.isNewRecord = store.record(result)
        result.best = store.best(for: current.song, difficulty: current.difficulty)
        if cleared, let date = current.dailyDate {
            streaks.recordClear(on: date)
        }
        screen = .result(result)
    }

    func showSelection() {
        stopCurrentGame()
        screen = .select
    }

    func best(for song: Song) -> Int {
        store.best(for: song, difficulty: difficulty)
    }

    func dailyStatus(on date: Date) -> DailyStatus {
        let daily = DailyChallenge(date: date)
        return DailyStatus(
            challenge: daily,
            best: store.best(for: daily.song, difficulty: daily.difficulty),
            isCleared: streaks.isCleared(on: date),
            streak: streaks.streak(on: date)
        )
    }

    private func play(_ selection: Selection, autoPlays: Bool) {
        stopCurrentGame()
        current = selection
        let chart = Chart(song: selection.song, difficulty: selection.difficulty)
        screen = .playing(makeSession(chart: chart, song: selection.song, autoPlays: autoPlays))
    }

    private func makeSession(chart: Chart, song: Song, autoPlays: Bool) -> GameSession {
        GameSession(
            chart: chart,
            feedback: makeFeedback(song, settings),
            inputOffset: settings.inputOffset,
            autoPlays: autoPlays
        )
    }

    private func stopCurrentGame() {
        switch screen {
        case .playing(let session): session.stop()
        case .practice(let practice): practice.session.stop()
        case .select, .result: break
        }
    }
}
