import XCTest
@testable import RhythmDodge

final class ChartTests: XCTestCase {
    private var allCharts: [(name: String, chart: Chart)] {
        Song.library.flatMap { song in
            Difficulty.allCases.map { (name: "\(song.id)-\($0.rawValue)", chart: Chart(song: song, difficulty: $0)) }
        }
    }

    func testSameSongProducesTheSameChart() {
        let song = Song.library[0]
        XCTAssertEqual(Chart(song: song, difficulty: .hard), Chart(song: song, difficulty: .hard))
        XCTAssertNotEqual(Chart(song: song, difficulty: .hard), Chart(song: song, difficulty: .easy))
    }

    func testWaltzNotesFollowThreeBeats() {
        let waltzes = Song.library.filter(\.isWaltz)
        XCTAssertEqual(waltzes.map(\.title), ["달빛 왈츠", "회전목마", "해돋이"])
        for song in waltzes {
            func beats(_ difficulty: Difficulty) -> [Int] {
                Chart(song: song, difficulty: difficulty).notes
                    .filter { $0.kind.isHittable }
                    .map { Int(($0.time / song.beatDuration).rounded()) % 3 }
            }
            XCTAssertTrue(beats(.easy).allSatisfy { $0 == 0 }, song.id)
            let normal = Dictionary(grouping: beats(.normal)) { $0 }.mapValues(\.count)
            XCTAssertLessThan(normal[2, default: 0], normal[0, default: 0], song.id)
            XCTAssertEqual(song.played(at: 0.75).beatsPerBar, 3)
        }
        XCTAssertEqual(waltzes[0].tempoText, "116 BPM · 3박자")
        XCTAssertEqual(Song.library[0].tempoText, "110 BPM")
    }

    func testLibrarySongsAreUnique() {
        XCTAssertEqual(Set(Song.library.map(\.id)).count, Song.library.count)
        XCTAssertEqual(Set(Song.library.map(\.title)).count, Song.library.count)
        XCTAssertEqual(Set(Song.library.map(\.seed)).count, Song.library.count)
    }

    func testTheNightSongsAreTheSlowestAndAFastOne() throws {
        let slow = try XCTUnwrap(Song.library.first { $0.id == "firefly" })
        let fast = try XCTUnwrap(Song.library.first { $0.id == "fireworks" })
        XCTAssertEqual(Song.library.map(\.beatsPerMinute).min(), slow.beatsPerMinute)
        XCTAssertLessThan(
            Chart(song: slow, difficulty: .normal).level,
            Chart(song: fast, difficulty: .normal).level
        )
        let night = try XCTUnwrap(Course.library.first { $0.id == "night" })
        XCTAssertEqual(night.songs.map(\.title), ["반딧불 숲", "심야 질주", "불꽃놀이"])
    }

    func testTheWinterCourseGetsFasterAndTheForestSongIsHarderThanTheSnowySong() throws {
        let snowy = try XCTUnwrap(Song.library.first { $0.id == "snowy-night" })
        let forest = try XCTUnwrap(Song.library.first { $0.id == "forest-run" })
        XCTAssertLessThan(Chart(song: snowy, difficulty: .hard).level, Chart(song: forest, difficulty: .hard).level)
        XCTAssertEqual(snowy.backdrop, .snow)
        let winter = try XCTUnwrap(Course.library.first { $0.id == "winter" })
        XCTAssertEqual(winter.songs.map(\.title), ["눈 오는 밤", "오래된 성당", "마지막 열차"])
        let tempos = winter.songs.map(\.beatsPerMinute)
        XCTAssertEqual(tempos, tempos.sorted())
    }

    func testTheAuroraSongIsADarkMusicBoxWithItsOwnNotes() throws {
        let aurora = try XCTUnwrap(Song.library.first { $0.id == "aurora" })
        XCTAssertEqual(aurora.mood, .dark)
        XCTAssertEqual(aurora.instrument, .musicBox)
        XCTAssertFalse(aurora.isWaltz)
        XCTAssertGreaterThan(aurora.length, 40)
        for other in Song.library where other != aurora {
            XCTAssertNotEqual(
                Chart(song: aurora, difficulty: .normal).notes.map(\.lane),
                Chart(song: other, difficulty: .normal).notes.map(\.lane),
                other.title
            )
        }
    }

    func testTheNorthernCourseGetsFasterThroughTheAuroraSong() throws {
        let course = try XCTUnwrap(Course.library.first { $0.id == "northern" })
        XCTAssertEqual(course.songs.map(\.title), ["눈 오는 밤", "오로라", "별빛 폭풍"])
        let tempos = course.songs.map(\.beatsPerMinute)
        XCTAssertEqual(tempos, tempos.sorted())
        let levels = course.songs.map { Chart(song: $0, difficulty: .normal).level }
        XCTAssertLessThan(levels[0], levels[2])
    }

    func testTheNewYearCourseStartsWithTheSunriseWaltz() throws {
        let sunrise = try XCTUnwrap(Song.library.last)
        XCTAssertEqual(sunrise.title, "해돋이")
        XCTAssertEqual(sunrise.mood, .bright)
        XCTAssertEqual(sunrise.backdrop, .embers)
        let course = try XCTUnwrap(Course.library.first { $0.id == "new-year" })
        XCTAssertEqual(course.songs.map(\.title), ["해돋이", "골목 시장", "불꽃놀이"])
        let tempos = course.songs.map(\.beatsPerMinute)
        XCTAssertEqual(tempos, tempos.sorted())
    }

    func testNotesAreSortedWithUniqueIdentifiers() {
        for (name, chart) in allCharts {
            XCTAssertEqual(Set(chart.notes.map(\.id)).count, chart.notes.count, name)
            XCTAssertEqual(chart.notes.map(\.time), chart.notes.map(\.time).sorted(), name)
        }
    }

    func testFirstNoteLeavesTimeToAppear() {
        for (name, chart) in allCharts {
            XCTAssertGreaterThanOrEqual(chart.notes.first?.time ?? 0, chart.approachTime, name)
        }
    }

    func testEveryChartHasBeatsAndObstacles() {
        for (name, chart) in allCharts {
            XCTAssertTrue(chart.notes.contains { $0.kind == .beat }, name)
            XCTAssertTrue(chart.notes.contains { $0.kind == .obstacle }, name)
        }
    }

    func testNothingElseHappensDuringAHold() {
        for (name, chart) in allCharts {
            let holds = chart.notes.filter(\.isHold)
            XCTAssertGreaterThan(holds.count, 1, name)
            for hold in holds {
                XCTAssertGreaterThan(hold.hold, 0.5, name)
                let next = chart.notes.first { $0.time > hold.time }
                XCTAssertGreaterThan(next?.time ?? chart.duration, hold.endTime + 0.2, name)
            }
        }
    }

    func testOnlyHardAndMasterChartsBlockTwoLanesAndLeaveTheNextNoteOpen() {
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                let name = "\(song.id)-\(difficulty.rawValue)"
                let notes = Chart(song: song, difficulty: difficulty).notes
                let walls = Dictionary(grouping: notes.filter { $0.kind == .obstacle }, by: \.time)
                let doubles = walls.filter { $0.value.count > 1 }
                XCTAssertEqual(doubles.isEmpty, [.easy, .normal].contains(difficulty), name)
                XCTAssertLessThan(doubles.count, walls.count, name)
                for (time, pair) in doubles {
                    let next = notes.first { $0.time > time && $0.kind.isHittable }
                    XCTAssertEqual(pair.count, 2, name)
                    XCTAssertEqual(Set(pair.map(\.lane)).count, 2, name)
                    XCTAssertFalse(pair.contains { $0.lane == next?.lane }, name)
                }
            }
        }
    }

    func testHarderDifficultyHasMoreNotes() {
        for song in Song.library {
            let counts = Difficulty.allCases.map { Chart(song: song, difficulty: $0).notes.count }
            XCTAssertEqual(counts, counts.sorted(), song.id)
            XCTAssertLessThan(counts[0], counts[2], song.id)
            XCTAssertLessThan(counts[2], counts[3], song.id)
        }
    }

    func testHarderDifficultyShowsNotesLater() {
        let times = Difficulty.allCases.map(\.approachTime)
        XCTAssertEqual(times, times.sorted(by: >))
        XCTAssertEqual(Set(times).count, Difficulty.allCases.count)
    }

    func testAutoPlayerClearsEveryChartPerfectly() {
        for (name, chart) in allCharts {
            var engine = GameEngine(chart: chart)
            for move in AutoPlayer(chart: chart).moves {
                _ = engine.tap(move.lane, at: move.time)
            }
            _ = engine.advance(to: chart.duration)
            let beats = chart.notes.filter { $0.kind.isHittable }.count
            XCTAssertEqual(engine.phase, .cleared, name)
            XCTAssertEqual(engine.board.count(of: .perfect), beats, name)
            XCTAssertEqual(engine.board.obstacleHits, 0, name)
            XCTAssertEqual(engine.board.completedHolds, chart.notes.filter(\.isHold).count, name)
            XCTAssertEqual(engine.board.brokenHolds, 0, name)
            XCTAssertEqual(engine.board.health, ScoreBoard.maximumHealth, name)
        }
    }
}
