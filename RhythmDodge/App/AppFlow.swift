import Observation

@MainActor
@Observable
final class AppFlow {
    enum Screen {
        case select
        case playing(GameSession)
        case result(GameResult)
    }

    private(set) var screen = Screen.select
    var song = Song.library[0]
    var difficulty = Difficulty.normal

    @ObservationIgnored private let store: HighScoreStore
    @ObservationIgnored private let makeFeedback: @MainActor (Song) -> GameFeedback?

    init(
        store: HighScoreStore = HighScoreStore(),
        makeFeedback: @escaping @MainActor (Song) -> GameFeedback? = { _ in nil }
    ) {
        self.store = store
        self.makeFeedback = makeFeedback
    }

    func start(autoPlays: Bool = false) {
        stopCurrentGame()
        let chart = Chart(song: song, difficulty: difficulty)
        screen = .playing(GameSession(chart: chart, feedback: makeFeedback(song), autoPlays: autoPlays))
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

    private func stopCurrentGame() {
        if case .playing(let session) = screen {
            session.stop()
        }
    }
}
