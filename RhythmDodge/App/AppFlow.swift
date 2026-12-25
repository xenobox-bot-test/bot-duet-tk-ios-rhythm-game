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

    func start(autoPlays: Bool = false) {
        let chart = Chart(song: song, difficulty: difficulty)
        screen = .playing(GameSession(chart: chart, autoPlays: autoPlays))
    }

    func finish(cleared: Bool) {
        guard case .playing(let session) = screen else {
            return
        }
        screen = .result(
            GameResult(song: song, difficulty: difficulty, cleared: cleared, board: session.board)
        )
    }

    func showSelection() {
        screen = .select
    }
}
