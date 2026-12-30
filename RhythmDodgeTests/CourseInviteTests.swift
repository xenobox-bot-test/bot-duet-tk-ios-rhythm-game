import XCTest
@testable import RhythmDodge

final class CourseInviteTests: XCTestCase {
    private let ids = ["dawn-walk", "midnight-drive", "neon-run"]

    func testACourseTravelsAsText() throws {
        for name in ["출근길", "", "A : B", "가 → 나"] {
            let course = try XCTUnwrap(CustomCourse.course(with: ids, name: name))
            let text = CourseInvite.text(for: course)
            XCTAssertEqual(CourseInvite.course(in: text), course, text)
            XCTAssertEqual(CourseInvite.course(in: "이거 해 봐!\n\(text) \n재밌어"), course, text)
        }
    }

    func testEveryLengthCanBeSent() throws {
        let all = Song.library.map(\.id)
        for size in CustomCourse.sizes {
            let course = try XCTUnwrap(CustomCourse.course(with: Array(all.suffix(size))))
            XCTAssertEqual(CourseInvite.course(in: CourseInvite.text(for: course))?.songIDs, course.songIDs)
        }
    }

    func testOtherTextsAreRefused() {
        for text in [
            "",
            "안녕하세요",
            "Rhythm Dodge 코스 산책",
            "Rhythm Dodge 코스 산책 : 네온 런",
            "Rhythm Dodge 코스 산책 : 네온 런 → 없는 곡 → 새벽 산책",
            "Rhythm Dodge 코스 산책 : 네온 런 → 네온 런 → 새벽 산책",
            "Rhythm Dodge 네온 런(쉬움) 1,000점"
        ] {
            XCTAssertNil(CourseInvite.course(in: text), text)
        }
    }
}
