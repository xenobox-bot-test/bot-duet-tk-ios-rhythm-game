import Foundation

enum CourseInvite {
    private static let opening = "Rhythm Dodge 코스 "
    private static let nameEnd = " : "
    private static let arrow = " → "

    static func text(for course: Course) -> String {
        opening + course.title + nameEnd + course.songs.map(\.title).joined(separator: arrow)
    }

    static func course(in text: String) -> Course? {
        text.split(whereSeparator: \.isNewline).lazy.compactMap { course(line: String($0)) }.first
    }

    static func savedText(for course: Course) -> String {
        "\(course.title) \(course.lengthText)을 가져왔어요. 저장을 누르면 내 코스가 돼요"
    }

    private static func course(line: String) -> Course? {
        guard let start = line.range(of: opening),
              let end = line.range(of: nameEnd, options: .backwards, range: start.upperBound..<line.endIndex) else {
            return nil
        }
        let titles = line[end.upperBound...].components(separatedBy: arrow).map {
            $0.trimmingCharacters(in: .whitespaces)
        }
        let songs = titles.compactMap { title in Song.library.first { $0.title == title } }
        guard songs.count == titles.count else {
            return nil
        }
        return CustomCourse.course(with: songs.map(\.id), name: String(line[start.upperBound..<end.lowerBound]))
    }
}
