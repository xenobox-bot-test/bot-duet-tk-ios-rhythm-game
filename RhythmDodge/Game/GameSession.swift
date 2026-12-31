import Foundation
import Observation

@MainActor
@Observable
final class GameSession {
    struct Intro: Equatable, Sendable {
        static let duration: TimeInterval = 1.4

        let title: String
        let detail: String
        var hint: String?
        var memo: String?
        var hasFinale = true
    }

    static let mistakeLead: TimeInterval = 2.5
    static let slowViewRate = 0.5
    static let stepBackSeconds: TimeInterval = 5

    private(set) var board: ScoreBoard
    private(set) var phase = GameEngine.Phase.playing
    private(set) var state = PlayState()
    private(set) var countdown: Int?
    private(set) var progress = 0.0
    private(set) var isFever = false
    private(set) var feverLeft: FeverLeft?
    private(set) var survivedSeconds = 0
    private(set) var isInterrupted = false
    private(set) var intro: Intro?
    private(set) var countInNumber: Int?
    private(set) var isSilent = false

    @ObservationIgnored let chart: Chart
    @ObservationIgnored let hue: Double
    @ObservationIgnored let best: Int
    @ObservationIgnored let bestCombo: Int?
    @ObservationIgnored let startTime: TimeInterval
    @ObservationIgnored let noteCount: Int
    @ObservationIgnored let rules: GameRules
    @ObservationIgnored let endlessBest: Int?
    @ObservationIgnored let target: FriendTarget?
    @ObservationIgnored let watching: Watching?
    @ObservationIgnored let viewRate: Double
    @ObservationIgnored let earliestStart: TimeInterval
    @ObservationIgnored private let silentFrom: TimeInterval?
    @ObservationIgnored let reachedBefore: Double?
    @ObservationIgnored private let ghost: GhostPath?
    @ObservationIgnored let feverSpot: Double?
    @ObservationIgnored private(set) var inputs: [PlayedInput] = []
    @ObservationIgnored private let recordedInputs: [PlayedInput]
    @ObservationIgnored private var replayedInputs: [PlayedInput]
    @ObservationIgnored private(set) var mistakes: [TimeInterval] = []
    @ObservationIgnored private let mistakesAhead: [TimeInterval]
    @ObservationIgnored private let window: JudgementWindow
    @ObservationIgnored private let inputOffset: TimeInterval
    @ObservationIgnored private(set) var pace = ScorePace()
    @ObservationIgnored private let rival: ScorePace?
    @ObservationIgnored private var engine: GameEngine
    @ObservationIgnored private var clock = GameClock()
    @ObservationIgnored private var autoPlayer: AutoPlayer?
    @ObservationIgnored private var lastFrame: TimeInterval = 0
    @ObservationIgnored private var beats: BeatCounter
    @ObservationIgnored private var alarm: ObstacleAlarm
    @ObservationIgnored private let countIn: CountIn
    @ObservationIgnored private let feedback: GameFeedback?
    @ObservationIgnored var onMistake: (() -> Void)?

    init(
        chart: Chart,
        feedback: GameFeedback? = nil,
        window: JudgementWindow = .standard,
        inputOffset: TimeInterval = 0,
        autoPlays: Bool = false,
        neverFails: Bool = false,
        hue: Double = 0.51,
        best: Int = 0,
        bestCombo: Int? = nil,
        rival: ScorePace? = nil,
        intro: Intro? = nil,
        startTime: TimeInterval = 0,
        rules: GameRules = GameRules(),
        endlessBest: Int? = nil,
        target: FriendTarget? = nil,
        watching: Watching? = nil,
        reachedBefore: Double? = nil,
        ghost: GhostPath? = nil,
        replayedInputs: [PlayedInput] = [],
        mistakesAhead: [TimeInterval] = [],
        viewRate: Double = 1,
        earliestStart: TimeInterval? = nil,
        silentFrom: TimeInterval? = nil
    ) {
        self.silentFrom = silentFrom
        self.viewRate = viewRate
        self.earliestStart = earliestStart ?? startTime
        self.watching = watching
        self.reachedBefore = reachedBefore
        self.ghost = ghost
        feverSpot = rules.savesFever && endlessBest == nil && chart.duration > 0
            ? FeverSpot.bestStart(in: chart, from: startTime).map { $0 / chart.duration }
            : nil
        recordedInputs = replayedInputs
        self.replayedInputs = replayedInputs
        self.mistakesAhead = mistakesAhead
        self.window = window
        self.inputOffset = inputOffset
        self.startTime = startTime
        noteCount = chart.notes.count(where: { $0.kind.isHittable && $0.time >= startTime })
        self.endlessBest = endlessBest
        self.target = target
        self.rules = rules
        board = ScoreBoard(rules: rules)
        self.intro = intro
        self.chart = chart
        self.best = best
        self.bestCombo = bestCombo
        self.rival = rival
        self.hue = hue
        self.feedback = feedback
        engine = GameEngine(
            chart: chart,
            window: window,
            inputOffset: autoPlays ? 0 : inputOffset,
            neverFails: neverFails,
            rules: rules
        )
        autoPlayer = autoPlays ? AutoPlayer(chart: chart) : nil
        beats = BeatCounter(beatDuration: chart.beatDuration, startTime: startTime)
        alarm = ObstacleAlarm(chart: chart)
        countIn = CountIn(chart: chart, startTime: startTime)
        feedback?.onInterruption = { [weak self] in
            self?.interrupt()
        }
        feedback?.prepare(at: startTime / viewRate)
    }

    var time: TimeInterval {
        engine.time
    }

    var reachedProgress: Double {
        chart.duration > 0 ? min(engine.time / chart.duration, 1) : 0
    }

    var isEndless: Bool {
        endlessBest != nil
    }

    var survivalText: String? {
        endlessBest.map { Endless.statusText(seconds: survivedSeconds, best: $0) }
    }

    var statusText: String {
        let position = isEndless ? Endless.timeText(Int(time)) : "곡의 \(Int(reachedProgress * 100))%"
        return "\(position) · \(board.score.formatted())점"
    }

    var lead: Int? {
        (ghost?.friendPace ?? rival)?.score(at: progress).map { board.score - $0 }
    }

    var practiceStart: TimeInterval? {
        isEndless || earliestStart > 0 ? nil : chart.sectionStart(before: engine.time)
    }

    var mistakeMarks: [Double] {
        guard chart.duration > 0 else {
            return []
        }
        return (watching == .replay ? mistakesAhead : mistakes).map { min(max($0 / chart.duration, 0), 1) }
    }

    var isDemo: Bool {
        watching == .demo
    }

    var nextMistakeStart: TimeInterval? {
        mistakesAhead.map { $0 - Self.mistakeLead }.first { $0 > engine.time }
    }

    func makeReplay(from time: TimeInterval = 0, rate: Double = 1, intro: Intro?, feedback: GameFeedback?) -> GameSession? {
        guard !inputs.isEmpty else {
            return nil
        }
        let replay = GameSession(
            chart: chart,
            feedback: feedback,
            window: window,
            inputOffset: inputOffset,
            neverFails: neverFails,
            hue: hue,
            intro: intro,
            startTime: max(startTime, time),
            rules: rules,
            endlessBest: endlessBest,
            watching: .replay,
            replayedInputs: inputs,
            mistakesAhead: mistakes,
            viewRate: rate,
            earliestStart: startTime
        )
        if time > startTime {
            replay.skip(to: time)
        }
        return replay
    }

    func continued(at rate: Double, from time: TimeInterval, feedback: GameFeedback?) -> GameSession? {
        guard watching != nil, engine.phase == .playing else {
            return nil
        }
        let start = max(earliestStart, time)
        let session = GameSession(
            chart: chart,
            feedback: feedback,
            window: window,
            inputOffset: inputOffset,
            autoPlays: autoPlayer != nil,
            neverFails: neverFails,
            hue: hue,
            startTime: start,
            rules: rules,
            endlessBest: endlessBest,
            watching: watching,
            reachedBefore: reachedBefore,
            replayedInputs: recordedInputs,
            mistakesAhead: mistakesAhead,
            viewRate: rate,
            earliestStart: earliestStart
        )
        if start > earliestStart {
            session.skip(to: start)
        }
        return session
    }

    func savedRun(isMirrored: Bool, speed: NoteSpeed, noteSeed: UInt64?) -> SavedRun? {
        guard !inputs.isEmpty, watching == nil else {
            return nil
        }
        return SavedRun(
            score: board.score,
            inputs: inputs,
            inputOffset: inputOffset,
            rules: rules,
            isMirrored: isMirrored,
            speed: speed,
            noteSeed: noteSeed
        )
    }

    var neverFails: Bool {
        engine.neverFails
    }

    var hasShield: Bool {
        engine.hasShield
    }

    var lane: Lane {
        engine.lane
    }

    var isRacingFriend: Bool {
        ghost?.friendPace != nil
    }

    var chaseText: String? {
        target?.chaseText(for: board.score, lead: isRacingFriend ? lead : nil) ?? board.chaseText(best: best, lead: lead)
    }

    var isAhead: Bool {
        (target == nil || isRacingFriend) && (lead ?? -1) >= 0
    }

    var ghostLane: Lane? {
        ghost?.lane(at: engine.time)
    }

    func frame(at now: TimeInterval) -> [GameEvent] {
        lastFrame = now
        updateState(at: now)
        guard state.acceptsInput else {
            return []
        }
        let time = clock.elapsed(at: now) * viewRate
        var events: [GameEvent] = []
        for move in autoPlayer?.movesDue(at: time) ?? [] {
            events += engine.tap(move.lane, at: move.time)
        }
        events += replayInputs(until: time)
        events += engine.advance(to: time)
        publish(events)
        if !isSilent, let silentFrom, engine.time >= silentFrom {
            isSilent = true
            feedback?.hush()
        }
        if beats.reachesNewBeat(at: engine.time), engine.phase == .playing, !isSilent {
            feedback?.beat()
        }
        if engine.phase == .playing, alarm.warns(at: engine.time, in: engine.lane) {
            feedback?.warn(in: engine.lane)
        }
        updateProgress()
        updateFever()
        updateCountIn()
        pace.record(score: engine.board.score, progress: reachedProgress)
        if intro != nil, engine.time >= startTime + Intro.duration {
            intro = nil
        }
        return events
    }

    func tap(_ lane: Lane, at now: TimeInterval) -> [GameEvent] {
        guard state.acceptsInput, autoPlayer == nil, watching == nil else {
            return []
        }
        let time = clock.elapsed(at: now)
        remember(.tap, lane, at: time)
        let events = engine.tap(lane, at: time)
        publish(events)
        return events
    }

    var isHolding: Bool {
        engine.holding != nil
    }

    func slide(to lane: Lane, at now: TimeInterval) -> [GameEvent] {
        guard state.acceptsInput, autoPlayer == nil, watching == nil else {
            return []
        }
        let time = clock.elapsed(at: now)
        remember(.slide, lane, at: time)
        let events = engine.slide(to: lane, at: time)
        publish(events)
        return events
    }

    func startFever(at now: TimeInterval) -> [GameEvent] {
        guard state.acceptsInput, autoPlayer == nil, watching == nil, engine.board.isFeverReady else {
            return []
        }
        let time = clock.elapsed(at: now)
        remember(.fever, engine.lane, at: time)
        let events = engine.startFever(at: time)
        publish(events)
        return events
    }

    func release(_ lane: Lane, at now: TimeInterval) -> [GameEvent] {
        guard state.acceptsInput, autoPlayer == nil, watching == nil else {
            return []
        }
        let time = clock.elapsed(at: now)
        remember(.release, lane, at: time)
        let events = engine.release(lane, at: time)
        publish(events)
        return events
    }

    func pause() {
        guard state.pause() else {
            return
        }
        clock.pause(at: lastFrame)
        countdown = nil
        feedback?.pause()
    }

    func interrupt() {
        guard state.phase != .paused else {
            return
        }
        pause()
        isInterrupted = state.phase == .paused
    }

    func resume() {
        guard state.resume(at: lastFrame) else {
            return
        }
        isInterrupted = false
        countdown = state.countdown(at: lastFrame)
    }

    func apply(_ settings: GameSettings) {
        feedback?.apply(settings)
    }

    func stop() {
        feedback?.stop()
    }

    private func remember(_ action: PlayedInput.Action, _ lane: Lane, at time: TimeInterval) {
        inputs.append(
            PlayedInput(action: action, lane: lane, inputTime: time, engineTime: max(time, engine.time))
        )
    }

    private func skip(to time: TimeInterval) {
        for move in autoPlayer?.movesDue(at: time) ?? [] {
            _ = engine.tap(move.lane, at: move.time)
        }
        _ = replayInputs(until: time)
        _ = engine.advance(to: time)
        board = engine.board
        updateProgress()
        updateFever()
    }

    private func replayInputs(until time: TimeInterval) -> [GameEvent] {
        let due = replayedInputs.prefix { $0.engineTime <= time }
        replayedInputs.removeFirst(due.count)
        return due.flatMap { engine.play($0) }
    }

    private func updateState(at now: TimeInterval) {
        switch state.phase {
        case .ready:
            if state.start() {
                clock.start(at: now - startTime / viewRate)
                feedback?.start()
            }
        case .resuming(let end):
            if now >= end, state.completeResume(at: now) {
                clock.resume(at: now)
                countdown = nil
                feedback?.resume(at: engine.time / viewRate)
            } else if countdown != state.countdown(at: now) {
                countdown = state.countdown(at: now)
            }
        case .running, .paused, .finished:
            break
        }
    }

    private func updateProgress() {
        let steps = 200.0
        let current = (reachedProgress * steps).rounded(.down) / steps
        if current != progress {
            progress = current
        }
        if isEndless, Int(engine.time) != survivedSeconds {
            survivedSeconds = Int(engine.time)
        }
    }

    private func updateCountIn() {
        let number = countIn.number(at: engine.time)
        if number != countInNumber {
            countInNumber = number
        }
    }

    private func updateFever() {
        let isActive = engine.board.isFever(at: engine.time)
        if isActive != isFever {
            isFever = isActive
        }
        let left = FeverLeft(board: engine.board, at: engine.time)
        if left != feverLeft {
            feverLeft = left
        }
    }

    private func publish(_ events: [GameEvent]) {
        guard !events.isEmpty else {
            return
        }
        if events.contains(where: \.isMistake) {
            mistakes.append(engine.time)
        }
        board = engine.board
        phase = engine.phase
        events.forEach { feedback?.play($0) }
        if engine.phase != .playing, state.finish() {
            feedback?.stop()
        }
        if engine.phase == .playing, events.contains(where: \.isMistake) {
            onMistake?()
        }
    }
}
