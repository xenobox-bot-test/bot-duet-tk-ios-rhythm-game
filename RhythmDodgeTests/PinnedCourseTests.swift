import XCTest
@testable import RhythmDodge

@MainActor
final class PinnedCourseTests: XCTestCase {
    func testTwoPinnedSongsAreEnough() throws {
        let ids = Song.library.map(\.id)
        XCTAssertNil(PinnedCourse.course(of: []))
        XCTAssertNil(PinnedCourse.course(of: [ids[0]]))
        XCTAssertNil(PinnedCourse.course(of: [ids[0], "unknown"]))
        let course = try XCTUnwrap(PinnedCourse.course(of: [ids[2], ids[0]]))
        XCTAssertEqual(Set(course.songIDs), [ids[0], ids[2]])
        XCTAssertFalse(course.keepsRecord)
    }

    func testTheCourseGetsFasterAndStaysShort() throws {
        let course = try XCTUnwrap(PinnedCourse.course(of: Set(Song.library.map(\.id))))
        XCTAssertEqual(course.songs.count, PinnedCourse.sizes.upperBound)
        let tempos = course.songs.map(\.beatsPerMinute)
        XCTAssertEqual(tempos, tempos.sorted())
    }

    func testPinningSongsMakesTheCoursePlayable() throws {
        let name = "pinned-course-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let flow = AppFlow(
            store: HighScoreStore(defaults: defaults),
            settingsStore: SettingsStore(defaults: defaults),
            selectionStore: SelectionStore(defaults: defaults)
        )
        flow.togglePin(Song.library[1])
        XCTAssertNil(flow.pinnedCourse)
        flow.togglePin(Song.library[3])
        let course = try XCTUnwrap(flow.pinnedCourse)
        flow.start(course)
        guard case .playing(let session) = flow.screen else {
            return XCTFail("The course did not start")
        }
        XCTAssertEqual(session.intro?.title, course.songs.first?.title)
        flow.showSelection()
        flow.togglePin(Song.library[3])
        XCTAssertNil(flow.pinnedCourse)
    }
}
