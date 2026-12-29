import Foundation

struct PracticePart: Identifiable, Equatable, Sendable {
    static let count = 6

    let song: Song
    let difficulty: Difficulty
    let index: Int

    var id: Int { index }

    var start: TimeInterval {
        song.length * Double(index) / Double(Self.count)
    }

    var title: String {
        index == 0 ? "처음부터" : "\(Endless.timeText(Int(start.rounded())))부터"
    }

    static func parts(of song: Song, _ difficulty: Difficulty) -> [PracticePart] {
        (0..<count).map { PracticePart(song: song, difficulty: difficulty, index: $0) }
    }
}
