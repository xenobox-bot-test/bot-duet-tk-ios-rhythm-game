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

    private(set) var screen = Screen.select
    var song = Song.library[0]
    var difficulty = Difficulty.normal

    var settings: GameSettings {
        didSet {
            settingsStore.save(settings)
        }
    }

    @ObservationIgnored private let store: HighScoreStore
    @ObservationIgnored private let settingsStore: SettingsStore
    @ObservationIgnored private let makeFeedback: @MainActor (Song, GameSettings) -> GameFeedback?

    init(
        store: HighScoreStore = HighScoreStore(),
        settingsStore: SettingsStore = SettingsStore(),
        makeFeedback: @escaping @MainActor (Song, GameSettings) -> GameFeedback? = { _, _ in nil }
    ) {
        self.store = store
        self.settingsStore = settingsStore
        settings = settingsStore.load()
        self.makeFeedback = makeFeedback
    }

    func start(autoPlays: Bool = false) {
        stopCurrentGame()
        screen = .playing(
            makeSession(chart: Chart(song: song, difficulty: difficulty), song: song, autoPlays: autoPlays)
        )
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
        guard case .playing(let session) = screen else {
            return
        }
        var result = GameResult(song: song, difficulty: difficulty, cleared: cleared, board: session.board)
        result.isNewRecord = store.record(result)
        result.best = store.best(for: song, difficulty: difficulty)
        screen = .result(result)
    }

    func showSelection() {
        stopCurrentGame()
        screen = .select
    }

    func best(for song: Song) -> Int {
        store.best(for: song, difficulty: difficulty)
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
