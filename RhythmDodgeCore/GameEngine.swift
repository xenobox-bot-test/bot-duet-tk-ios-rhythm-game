import Foundation

enum GameEvent: Equatable, Sendable {
    case judged(Note, Judgement, TimingSide? = nil)
    case obstacleHit(Note)
    case obstacleBlocked(Note)
    case obstacleDodged(Note, isClose: Bool = false)
    case holdCompleted(Note)
    case holdBroken(Note)
    case feverStarted
    case finished(cleared: Bool)

    var isMistake: Bool {
        switch self {
        case .judged(_, .miss, _), .obstacleHit, .holdBroken: true
        default: false
        }
    }

    var lane: Lane {
        switch self {
        case .judged(let note, _, _), .obstacleHit(let note), .obstacleBlocked(let note), .obstacleDodged(let note, _),
             .holdCompleted(let note), .holdBroken(let note):
            note.lane
        case .feverStarted, .finished:
            .center
        }
    }
}

struct GameEngine: Sendable {
    enum Phase: Equatable, Sendable {
        case playing
        case cleared
        case failed
    }

    static let obstacleHalfWidth: TimeInterval = 0.08
    static let closeDodgeWindow: TimeInterval = 0.15
    static let holdReleaseWindow: TimeInterval = 0.15

    let chart: Chart
    let inputOffset: TimeInterval
    let neverFails: Bool
    private(set) var time: TimeInterval = 0
    private(set) var lane = Lane.center
    private(set) var board: ScoreBoard
    private(set) var phase = Phase.playing
    private(set) var hasShield = false
    private(set) var holding: Note?
    private var track: NoteTrack
    private var obstacles: [Note]
    private var departures: [Lane: TimeInterval] = [:]

    init(
        chart: Chart,
        window: JudgementWindow = .standard,
        inputOffset: TimeInterval = 0,
        neverFails: Bool = false,
        rules: GameRules = GameRules()
    ) {
        board = ScoreBoard(rules: rules)
        self.chart = chart
        self.inputOffset = inputOffset
        self.neverFails = neverFails
        track = NoteTrack(notes: chart.notes, window: window)
        obstacles = chart.notes.filter { $0.kind == .obstacle }
    }

    mutating func advance(to newTime: TimeInterval) -> [GameEvent] {
        guard phase == .playing, newTime >= time else {
            return []
        }
        var events: [GameEvent] = []
        while phase == .playing, let step = nextStep(until: newTime) {
            time = max(time, step.time)
            apply(step, to: &events)
        }
        if phase == .playing {
            time = newTime
            if newTime >= chart.duration, track.pending.isEmpty, obstacles.isEmpty, holding == nil {
                finish(as: .cleared, events: &events)
            }
        }
        return events
    }

    mutating func tap(_ newLane: Lane, at inputTime: TimeInterval) -> [GameEvent] {
        let tapTime = max(inputTime, time)
        var events = advance(to: tapTime)
        guard phase == .playing else {
            return events
        }
        if let note = holding, note.lane != newLane {
            endHold(note, at: inputTime - inputOffset, events: &events)
        }
        if lane != newLane {
            departures[lane] = tapTime
            lane = newLane
        }
        events += advance(to: tapTime)
        guard phase == .playing else {
            return events
        }
        if let hit = track.hit(lane: newLane, at: inputTime - inputOffset) {
            let fevers = board.fevers
            board.record(hit.judgement, offset: hit.offset, at: hit.note.time, in: hit.note.lane)
            hasShield = hasShield || hit.note.kind == .shield
            if hit.note.kind != .beat {
                board.recordBonusNote()
            }
            if hit.note.kind == .heart {
                board.recordHeart()
            }
            if hit.note.kind == .bolt {
                board.recordBolt(at: hit.note.time)
            }
            events.append(.judged(hit.note, hit.judgement, hit.side))
            if board.fevers > fevers {
                events.append(.feverStarted)
            }
            if hit.note.isHold {
                holding = hit.note
            }
        }
        return events
    }

    mutating func slide(to newLane: Lane, at inputTime: TimeInterval) -> [GameEvent] {
        let slideTime = max(inputTime, time)
        let events = advance(to: slideTime)
        guard phase == .playing, holding == nil, lane != newLane else {
            return events
        }
        departures[lane] = slideTime
        lane = newLane
        return events + advance(to: slideTime)
    }

    mutating func startFever(at inputTime: TimeInterval) -> [GameEvent] {
        let events = advance(to: max(inputTime, time))
        guard phase == .playing, board.startFever(at: time) else {
            return events
        }
        return events + [.feverStarted]
    }

    mutating func release(_ releasedLane: Lane, at inputTime: TimeInterval) -> [GameEvent] {
        var events = advance(to: max(inputTime, time))
        if phase == .playing, let note = holding, note.lane == releasedLane {
            endHold(note, at: inputTime - inputOffset, events: &events)
        }
        return events
    }

    mutating func play(_ input: PlayedInput) -> [GameEvent] {
        let events = advance(to: input.engineTime)
        switch input.action {
        case .tap: return events + tap(input.lane, at: input.inputTime)
        case .release: return events + release(input.lane, at: input.inputTime)
        case .slide: return events + slide(to: input.lane, at: input.inputTime)
        case .fever: return events + startFever(at: input.inputTime)
        }
    }
}

private extension GameEngine {
    enum Step {
        case expireBeat(Note, TimeInterval)
        case hitObstacle(Int, TimeInterval)
        case passObstacle(Int, TimeInterval)
        case completeHold(Note, TimeInterval)

        var time: TimeInterval {
            switch self {
            case .expireBeat(_, let time), .hitObstacle(_, let time), .passObstacle(_, let time),
                 .completeHold(_, let time):
                time
            }
        }
    }

    var lateAllowance: TimeInterval {
        max(inputOffset, 0)
    }

    func nextStep(until limit: TimeInterval) -> Step? {
        var best: Step?
        if let note = track.pending.first, track.window.isExpired(noteTime: note.time + lateAllowance, at: limit) {
            best = .expireBeat(note, note.time + lateAllowance + track.window.good)
        }
        if let note = holding, note.endTime <= limit, best.map({ note.endTime < $0.time }) ?? true {
            best = .completeHold(note, note.endTime)
        }
        for (index, note) in obstacles.enumerated() {
            let start = note.time - Self.obstacleHalfWidth
            let end = note.endTime + Self.obstacleHalfWidth
            guard start <= limit else {
                break
            }
            let contact = max(start, time)
            let step: Step
            if note.lane == lane, contact < end {
                step = .hitObstacle(index, contact)
            } else if end <= limit {
                step = .passObstacle(index, end)
            } else {
                continue
            }
            if best.map({ step.time < $0.time }) ?? true {
                best = step
            }
        }
        return best
    }

    mutating func apply(_ step: Step, to events: inout [GameEvent]) {
        switch step {
        case .expireBeat(let note, _):
            track.removeFirst()
            board.record(.miss, at: note.time, in: note.lane)
            events.append(.judged(note, .miss))
        case .hitObstacle(let index, _):
            let note = obstacles.remove(at: index)
            if hasShield {
                hasShield = false
                board.recordBlockedObstacle()
                events.append(.obstacleBlocked(note))
            } else {
                board.recordObstacleHit(NoteGuide(hitting: note, in: chart))
                events.append(.obstacleHit(note))
            }
        case .passObstacle(let index, let end):
            let note = obstacles.remove(at: index)
            let isClose = isCloseDodge(note)
            board.recordDodge()
            if isClose {
                board.recordCloseDodge(at: end)
            }
            events.append(.obstacleDodged(note, isClose: isClose))
        case .completeHold(let note, let end):
            endHold(note, at: end, events: &events)
        }
        failIfNeeded(events: &events)
    }

    mutating func failIfNeeded(events: inout [GameEvent]) {
        guard phase == .playing, !neverFails else {
            return
        }
        if board.health == 0 || board.rules.endsOnMistake && board.mistakes > 0 {
            finish(as: .failed, events: &events)
        }
    }

    mutating func endHold(_ note: Note, at releaseTime: TimeInterval, events: inout [GameEvent]) {
        holding = nil
        let completed = releaseTime >= note.endTime - Self.holdReleaseWindow
        board.recordHold(completed: completed, at: releaseTime)
        events.append(completed ? .holdCompleted(note) : .holdBroken(note))
        failIfNeeded(events: &events)
    }

    func isCloseDodge(_ note: Note) -> Bool {
        guard let departure = departures[note.lane] else {
            return false
        }
        let margin = note.time - Self.obstacleHalfWidth - departure
        return (0...Self.closeDodgeWindow).contains(margin)
    }

    mutating func finish(as result: Phase, events: inout [GameEvent]) {
        phase = result
        events.append(.finished(cleared: result == .cleared))
    }
}
