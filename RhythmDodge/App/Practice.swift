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

    @ObservationIgnored let guide: NoteGuide?
    @ObservationIgnored let returnsTo: Song?
    @ObservationIgnored private let makeSession: (Chart) -> GameSession

    init(guide: NoteGuide? = nil, returnsTo: Song? = nil, makeSession: @escaping (Chart) -> GameSession) {
        self.guide = guide
        self.returnsTo = returnsTo
        self.makeSession = makeSession
        session = makeSession(guide?.trialChart ?? PracticeStage.hit.chart)
    }

    var title: String {
        guard let guide else {
            return "연습 \(stage.rawValue + 1)/\(PracticeStage.allCases.count) · \(stage.title)"
        }
        return "연습 · \(guide.title)"
    }

    var text: String {
        guide?.text ?? stage.guide
    }

    private var chart: Chart {
        guide?.trialChart ?? stage.chart
    }

    private var isPassed: Bool {
        guide?.isPassed(with: session.board) ?? stage.isPassed(with: session.board)
    }

    func finishStage() {
        guard status != .completed else {
            return
        }
        guard isPassed else {
            status = .retrying
            session = makeSession(chart)
            return
        }
        guard guide == nil, let next = stage.next else {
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
        session = makeSession(chart)
    }
}
