import Observation

@MainActor
@Observable
final class Practice {
    enum Status: Equatable {
        case playing
        case retrying
        case completed
    }

    private(set) var stage = PracticeStage.hit
    private(set) var status = Status.playing
    private(set) var session: GameSession

    @ObservationIgnored private let makeSession: (Chart) -> GameSession

    init(makeSession: @escaping (Chart) -> GameSession) {
        self.makeSession = makeSession
        session = makeSession(PracticeStage.hit.chart)
    }

    func finishStage() {
        guard status != .completed else {
            return
        }
        guard stage.isPassed(with: session.board) else {
            status = .retrying
            session = makeSession(stage.chart)
            return
        }
        guard let next = stage.next else {
            status = .completed
            return
        }
        stage = next
        status = .playing
        session = makeSession(next.chart)
    }

    func restartStage() {
        session.stop()
        status = .playing
        session = makeSession(stage.chart)
    }
}
