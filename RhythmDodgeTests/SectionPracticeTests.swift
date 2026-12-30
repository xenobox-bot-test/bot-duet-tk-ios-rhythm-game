import XCTest
@testable import RhythmDodge

private struct UnexpectedScreen: Error {}

@MainActor
final class SectionPracticeTests: XCTestCase {
    private func withFlow(_ body: (AppFlow, HighScoreStore) throws -> Void) throws {
        let name = "section-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = HighScoreStore(defaults: defaults)
        try body(
            AppFlow(
                store: store,
                streaks: DailyStreakStore(defaults: defaults),
                settingsStore: SettingsStore(defaults: defaults),
                progressStore: PlayerProgressStore(defaults: defaults),
                statsStore: PlayerStatsStore(defaults: defaults),
                missionStore: DailyMissionStore(defaults: defaults)
            ),
            store
        )
    }

    private func game(in flow: AppFlow) throws -> GameSession {
        guard case .playing(let session) = flow.screen else {
            throw UnexpectedScreen()
        }
        return session
    }

    private func outcome(in flow: AppFlow) throws -> GameResult {
        guard case .result(let result) = flow.screen else {
            throw UnexpectedScreen()
        }
        return result
    }

    private func fail(_ flow: AppFlow, at time: TimeInterval) throws -> GameResult {
        flow.start(autoPlays: true)
        let session = try game(in: flow)
        _ = session.frame(at: 0)
        _ = session.frame(at: time)
        flow.finish(cleared: false)
        return try outcome(in: flow)
    }

    func testTheSectionBeginsShortlyBeforeTheFailure() {
        let chart = Chart(song: Song.library[0], difficulty: .normal)
        let opening = chart.notes[0].time
        XCTAssertNil(chart.sectionStart(before: opening + Chart.sectionLead - 0.1))
        XCTAssertEqual(chart.sectionStart(before: 20), 16)
        let section = chart.section(from: 16)
        XCTAssertEqual(section.notes, chart.notes.filter { $0.time >= 16 })
        XCTAssertEqual(section.duration, chart.duration)
    }

    func testTheSessionStartsInTheMiddleOfTheSong() {
        let note = Note(id: 0, kind: .beat, lane: .left, time: 12)
        let session = GameSession(
            chart: Chart(notes: [note], approachTime: 1, duration: 14),
            intro: GameSession.Intro(title: "곡", detail: "구간"),
            startTime: 10
        )
        XCTAssertEqual(session.frame(at: 100), [])
        XCTAssertEqual(session.time, 10)
        XCTAssertNotNil(session.intro)
        _ = session.frame(at: 101.5)
        XCTAssertNil(session.intro)
        XCTAssertEqual(session.tap(.left, at: 102), [.judged(note, .perfect)])
    }

    func testAFailureOffersASectionThatIsNotRecorded() throws {
        try withFlow { flow, store in
            let failure = try fail(flow, at: 20)
            XCTAssertEqual(try XCTUnwrap(failure.sectionStart), 16, accuracy: 0.001)
            let stats = flow.stats
            let progress = flow.progress
            flow.startSection()
            let session = try game(in: flow)
            XCTAssertTrue(session.neverFails)
            XCTAssertEqual(session.startTime, 16 - session.chart.approachTime, accuracy: 0.001)
            XCTAssertGreaterThanOrEqual(try XCTUnwrap(session.chart.notes.first).time, 16 - 0.001)
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            XCTAssertEqual(session.phase, .cleared)
            flow.finish(cleared: true)
            let practice = try outcome(in: flow)
            XCTAssertTrue(practice.isSection)
            XCTAssertEqual(practice.outcomeText, "연습 끝")
            XCTAssertEqual(practice.recordText, "구간 연습 · 기록 안 됨")
            XCTAssertTrue(practice.shareText.hasSuffix("구간 연습"))
            XCTAssertNil(practice.suggestedDifficulty)
            XCTAssertEqual(store.best(for: practice.song, difficulty: practice.difficulty), 0)
            XCTAssertEqual(flow.stats, stats)
            XCTAssertEqual(flow.progress, progress)
        }
    }

    func testAnyPartOfASongCanBePractised() throws {
        let song = Song.library[4]
        let parts = PracticePart.parts(of: song, .hard)
        XCTAssertEqual(parts.count, PracticePart.count)
        XCTAssertEqual(parts[0].title, "처음부터")
        XCTAssertEqual(parts[0].start, 0)
        XCTAssertTrue(parts[1].title.hasSuffix("부터"))
        XCTAssertLessThan(parts[5].start, song.length)
        try withFlow { flow, store in
            let chosen = flow.song
            flow.practice(parts[3])
            let session = try game(in: flow)
            XCTAssertTrue(session.neverFails)
            XCTAssertEqual(session.startTime, parts[3].start - session.chart.approachTime, accuracy: 0.001)
            XCTAssertGreaterThanOrEqual(try XCTUnwrap(session.chart.notes.first).time, parts[3].start)
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
            let practice = try outcome(in: flow)
            XCTAssertTrue(practice.isSection)
            XCTAssertEqual(practice.song, song)
            XCTAssertEqual(practice.difficulty, .hard)
            XCTAssertEqual(store.best(for: song, difficulty: .hard), 0)
            XCTAssertEqual(flow.song, chosen)
        }
    }

    func testOnePartCanBePractisedAlone() throws {
        let song = Song.library[4]
        let part = PracticePart.parts(of: song, .hard)[2].only
        let end = try XCTUnwrap(part.end)
        XCTAssertNil(PracticePart.parts(of: song, .hard)[2].end)
        XCTAssertNil(PracticePart.parts(of: song, .hard)[5].only.end)
        XCTAssertTrue(part.onlyTitle.contains("~"))
        try withFlow { flow, _ in
            flow.practice(part)
            let session = try game(in: flow)
            let times = session.chart.notes.map(\.time)
            XCTAssertGreaterThanOrEqual(try XCTUnwrap(times.min()), part.start)
            XCTAssertLessThan(try XCTUnwrap(times.max()), end)
            XCTAssertLessThan(session.chart.duration, song.length)
            XCTAssertGreaterThan(session.chart.duration, end)
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
            flow.startSection(at: 0.6)
            let slow = try game(in: flow)
            XCTAssertEqual(slow.chart.notes.count, times.count)
            flow.finish(cleared: true)
            flow.startWholeSong()
            let whole = try game(in: flow)
            XCTAssertGreaterThan(whole.chart.notes.count, times.count)
            XCTAssertFalse(whole.neverFails)
        }
    }

    func testAPartCanStartSlowly() throws {
        let song = Song.library[2]
        let part = PracticePart.parts(of: song, .normal)[1].only
        XCTAssertEqual(PracticeSpeed.rates.map(PracticeSpeed.name), ["60%", "75%", "90%", "원래 속도"])
        try withFlow { flow, _ in
            flow.practice(part)
            let normal = try game(in: flow).chart
            flow.practice(part.played(at: 0.6))
            let slow = try game(in: flow).chart
            XCTAssertEqual(slow.notes.count, normal.notes.count)
            XCTAssertEqual(slow.duration, normal.duration / 0.6, accuracy: 0.001)
            flow.finish(cleared: true)
            XCTAssertEqual(try outcome(in: flow).sectionRate, 0.6)
        }
    }

    private func finishPerfectly(_ flow: AppFlow) throws {
        let session = try game(in: flow)
        _ = session.frame(at: 0)
        for move in AutoPlayer(chart: session.chart).moves {
            _ = session.tap(move.lane, at: move.time - session.startTime)
        }
        _ = session.frame(at: session.chart.duration)
        flow.finish(cleared: true)
    }

    private func playPerfectly(_ flow: AppFlow) throws -> GameResult {
        try finishPerfectly(flow)
        return try outcome(in: flow)
    }

    func testAPartRepeatsUntilItIsCleanThreeTimes() throws {
        try withFlow { flow, _ in
            flow.settings.repeatsPart = true
            flow.practice(PracticePart.parts(of: Song.library[0], .easy)[2].only)
            XCTAssertEqual(try game(in: flow).intro?.detail, CleanStreak.repeatText(attempt: 1, count: 0))
            try finishPerfectly(flow)
            XCTAssertEqual(try game(in: flow).intro?.detail, CleanStreak.repeatText(attempt: 2, count: 1))
            flow.finish(cleared: true)
            XCTAssertEqual(try game(in: flow).intro?.detail, CleanStreak.repeatText(attempt: 3, count: 0))
            try finishPerfectly(flow)
            try finishPerfectly(flow)
            XCTAssertEqual(try playPerfectly(flow).cleanRuns, CleanStreak.goal)
        }
    }

    func testTheResultCanStartTheRepeat() throws {
        try withFlow { flow, _ in
            flow.practice(PracticePart.parts(of: Song.library[0], .easy)[1].only)
            flow.finish(cleared: true)
            XCTAssertTrue(try outcome(in: flow).isChosenPart)
            flow.repeatPart()
            XCTAssertTrue(flow.settings.repeatsPart)
            XCTAssertEqual(try game(in: flow).intro?.detail, CleanStreak.repeatText(attempt: 1, count: 0))
            flow.finish(cleared: true)
            XCTAssertEqual(try game(in: flow).intro?.detail, CleanStreak.repeatText(attempt: 2, count: 0))
        }
    }

    func testOnlyAChosenPartRepeats() throws {
        try withFlow { flow, _ in
            flow.settings.repeatsPart = true
            flow.practice(PracticePart.parts(of: Song.library[0], .easy)[2])
            XCTAssertNotEqual(try game(in: flow).intro?.detail, CleanStreak.repeatText(attempt: 1, count: 0))
            flow.finish(cleared: true)
            XCTAssertTrue(try outcome(in: flow).isSection)
            XCTAssertFalse(try outcome(in: flow).isChosenPart)
        }
    }

    func testTheRepeatSaysHowFarTheStreakIs() {
        XCTAssertEqual(CleanStreak.repeatText(attempt: 1, count: 2), "실수 없이 3번 이어서 끝낼 때까지 반복해요")
        XCTAssertEqual(CleanStreak.repeatText(attempt: 4, count: 2), "4번째 · 실수 없이 2번 이어졌어요")
        XCTAssertEqual(CleanStreak.repeatText(attempt: 5, count: 0), "5번째 · 다시 처음부터 이어 봐요")
    }

    func testCleanRunsOfTheSamePartAreCounted() throws {
        try withFlow { flow, _ in
            let parts = PracticePart.parts(of: Song.library[0], .easy)
            flow.practice(parts[2].only)
            XCTAssertEqual(try playPerfectly(flow).cleanRuns, 1)
            flow.restart()
            XCTAssertEqual(try playPerfectly(flow).cleanRuns, 2)
            flow.startSection(at: 0.75)
            XCTAssertEqual(try playPerfectly(flow).cleanRuns, 1)
            flow.restart()
            let session = try game(in: flow)
            _ = session.frame(at: 0)
            _ = session.frame(at: session.chart.duration)
            flow.finish(cleared: true)
            XCTAssertEqual(try outcome(in: flow).cleanRuns, 0)
            flow.practice(parts[3].only)
            XCTAssertEqual(try playPerfectly(flow).cleanRuns, 1)
        }
    }

    func testTheCleanRunTextSuggestsTheNextStep() {
        XCTAssertNil(CleanStreak.text(for: 0, rate: 1))
        XCTAssertNotNil(CleanStreak.text(for: 1, rate: 1))
        XCTAssertEqual(CleanStreak.text(for: 2, rate: 1), "실수 없이 2번 연속")
        XCTAssertTrue(CleanStreak.text(for: 3, rate: 0.75)?.contains("더 빠르게") == true)
        XCTAssertTrue(CleanStreak.text(for: 4, rate: 1)?.contains("처음부터") == true)
    }

    func testEveryPartHasNotesToPlay() {
        for song in Song.library {
            for part in PracticePart.parts(of: song, .easy) {
                XCTAssertFalse(Chart(song: song, difficulty: .easy).section(from: part.start, to: part.only.end).notes.isEmpty)
            }
        }
    }

    func testAPausedGameCanTurnIntoPractice() throws {
        try withFlow { flow, store in
            flow.start(autoPlays: true)
            let whole = try game(in: flow)
            _ = whole.frame(at: 0)
            XCTAssertNil(whole.practiceStart)
            flow.practiceFromHere()
            XCTAssertTrue(try game(in: flow) === whole)
            _ = whole.frame(at: 20)
            whole.pause()
            flow.practiceFromHere()
            let section = try game(in: flow)
            XCTAssertFalse(section === whole)
            XCTAssertEqual(section.startTime, 16 - section.chart.approachTime, accuracy: 0.001)
            XCTAssertTrue(section.neverFails)
            XCTAssertNil(section.practiceStart)
            _ = section.frame(at: 0)
            _ = section.frame(at: section.chart.duration)
            flow.finish(cleared: true)
            let practice = try outcome(in: flow)
            XCTAssertTrue(practice.isSection)
            XCTAssertEqual(store.best(for: practice.song, difficulty: practice.difficulty), 0)
        }
    }

    func testPracticeFromACourseLeavesTheCourse() throws {
        try withFlow { flow, _ in
            flow.start(Course.library[0], autoPlays: true)
            let session = try game(in: flow)
            _ = session.frame(at: 0)
            _ = session.frame(at: 20)
            flow.practiceFromHere()
            flow.finish(cleared: true)
            XCTAssertTrue(try outcome(in: flow).isSection)
        }
    }

    func testADemoTurnsIntoPracticeWhereItIs() throws {
        try withFlow { flow, _ in
            flow.watchDemo()
            let demo = try game(in: flow)
            _ = demo.frame(at: 0)
            _ = demo.frame(at: 20)
            flow.toggleSlowView()
            let slow = try game(in: flow)
            XCTAssertGreaterThan(slow.startTime, 0)
            XCTAssertEqual(try XCTUnwrap(slow.practiceStart), 16, accuracy: 0.001)
            flow.practiceFromHere()
            let section = try game(in: flow)
            XCTAssertNil(section.watching)
            XCTAssertEqual(section.viewRate, 1)
            XCTAssertEqual(section.startTime, 16 - section.chart.approachTime, accuracy: 0.001)
            XCTAssertNil(section.practiceStart)
            _ = section.frame(at: 0)
            _ = section.frame(at: section.chart.duration)
            flow.finish(cleared: true)
            XCTAssertTrue(try outcome(in: flow).isSection)
        }
    }

    func testAReplayTurnsIntoPracticeWhereItIs() throws {
        try withFlow { flow, _ in
            flow.settings.neverFails = true
            flow.start()
            let played = try game(in: flow)
            _ = played.frame(at: 0)
            _ = played.tap(.left, at: 0.1)
            _ = played.frame(at: played.chart.duration)
            flow.finish(cleared: true)
            flow.watchReplay()
            let replay = try game(in: flow)
            _ = replay.frame(at: 0)
            _ = replay.frame(at: 20)
            flow.practiceFromHere()
            let section = try game(in: flow)
            XCTAssertNil(section.watching)
            XCTAssertGreaterThan(section.startTime, 0)
            flow.finish(cleared: true)
            XCTAssertTrue(try outcome(in: flow).isSection)
        }
    }

    func testEndlessGamesCannotTurnIntoPractice() throws {
        try withFlow { flow, _ in
            flow.startEndless(seed: 1, autoPlays: true)
            let endless = try game(in: flow)
            _ = endless.frame(at: 0)
            _ = endless.frame(at: 20)
            XCTAssertNil(endless.practiceStart)
        }
    }

    func testRetryRepeatsTheSectionUntilTheWholeSongIsChosen() throws {
        try withFlow { flow, _ in
            _ = try fail(flow, at: 20)
            flow.startSection()
            flow.restart()
            XCTAssertGreaterThan(try game(in: flow).startTime, 0)
            flow.startWholeSong()
            let session = try game(in: flow)
            XCTAssertEqual(session.startTime, 0)
            XCTAssertFalse(session.neverFails)
            XCTAssertEqual(session.chart, Chart(song: flow.song, difficulty: flow.difficulty))
            flow.showSelection()
        }
    }

    func testASlowerChartKeepsItsShape() {
        let chart = Chart(song: Song.library[0], difficulty: .hard)
        let slow = chart.played(at: 0.5)
        XCTAssertEqual(slow.notes.map(\.lane), chart.notes.map(\.lane))
        XCTAssertEqual(slow.notes.map(\.id), chart.notes.map(\.id))
        XCTAssertEqual(slow.notes.map(\.time), chart.notes.map { $0.time * 2 })
        XCTAssertEqual(slow.notes.map(\.hold), chart.notes.map { $0.hold * 2 })
        XCTAssertEqual(slow.duration, chart.duration * 2)
        XCTAssertEqual(slow.beatDuration, Song.library[0].played(at: 0.5).beatDuration, accuracy: 0.0001)
        XCTAssertEqual(chart.played(at: 1), chart)
    }

    func testTheSectionCanBePlayedSlowlyAndAtFullSpeedAgain() throws {
        try withFlow { flow, _ in
            _ = try fail(flow, at: 20)
            flow.startSection(at: Chart.slowRate)
            let slow = try game(in: flow)
            XCTAssertEqual(slow.chart.beatDuration, flow.song.beatDuration / Chart.slowRate, accuracy: 0.0001)
            XCTAssertEqual(slow.startTime, 16 / Chart.slowRate - slow.chart.approachTime, accuracy: 0.001)
            XCTAssertEqual(slow.intro?.detail.contains("75"), true)
            _ = slow.frame(at: 0)
            _ = slow.frame(at: slow.chart.duration)
            flow.finish(cleared: true)
            let practice = try outcome(in: flow)
            XCTAssertEqual(practice.sectionRate, Chart.slowRate)
            XCTAssertEqual(practice.song, flow.song)
            flow.startSection()
            XCTAssertEqual(try game(in: flow).chart.beatDuration, flow.song.beatDuration, accuracy: 0.0001)
            flow.startWholeSong()
            XCTAssertEqual(try game(in: flow).chart, Chart(song: flow.song, difficulty: flow.difficulty))
            flow.showSelection()
        }
    }

    func testPracticeGoesUpOneStepWhenPlayedWellAndDownWhenNot() {
        XCTAssertEqual(PracticeSpeed.next(after: 0.6, playedWell: true), 0.75)
        XCTAssertEqual(PracticeSpeed.next(after: 0.75, playedWell: true), 0.9)
        XCTAssertEqual(PracticeSpeed.next(after: 0.9, playedWell: true), 1)
        XCTAssertNil(PracticeSpeed.next(after: 1, playedWell: true))
        XCTAssertEqual(PracticeSpeed.next(after: 1, playedWell: false), 0.9)
        XCTAssertEqual(PracticeSpeed.next(after: 0.75, playedWell: false), 0.6)
        XCTAssertNil(PracticeSpeed.next(after: 0.6, playedWell: false))
        XCTAssertEqual(PracticeSpeed.rates.map(PracticeSpeed.title), ["60% 속도로", "75% 속도로", "90% 속도로", "원래 속도로"])
    }

    func testTheResultSuggestsTheNextSpeedOnlyForPractice() throws {
        try withFlow { flow, _ in
            XCTAssertNil(try fail(flow, at: 20).suggestedRate)
            flow.startSection(at: Chart.slowRate)
            let slow = try game(in: flow)
            _ = slow.frame(at: 0)
            _ = slow.frame(at: slow.chart.duration)
            flow.finish(cleared: true)
            let missed = try outcome(in: flow)
            XCTAssertEqual(missed.suggestedRate, 0.6)
            flow.startSection(at: 0.6)
            XCTAssertEqual(try game(in: flow).intro?.detail.contains("60"), true)
            var well = GameResult(song: missed.song, difficulty: missed.difficulty, cleared: true, board: perfectBoard)
            well.isSection = true
            well.sectionRate = Chart.slowRate
            XCTAssertEqual(well.suggestedRate, 0.9)
            flow.showSelection()
        }
    }

    private var perfectBoard: ScoreBoard {
        var board = ScoreBoard()
        for index in 0..<20 {
            board.record(.perfect, at: Double(index))
        }
        return board
    }

    func testAnEarlyFailureHasNoSection() throws {
        try withFlow { flow, _ in
            XCTAssertNil(try fail(flow, at: 3).sectionStart)
            flow.startSection()
            XCTAssertNoThrow(try outcome(in: flow))
        }
    }
}
