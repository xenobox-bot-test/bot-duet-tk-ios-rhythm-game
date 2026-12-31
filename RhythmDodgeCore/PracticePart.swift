import Foundation

struct PracticePart: Identifiable, Equatable, Sendable {
    static let count = 6
    static let rewindSeconds: TimeInterval = 2

    let song: Song
    let difficulty: Difficulty
    let index: Int
    var endsAtNext = false
    var rate = 1.0

    var id: Int { index }

    var start: TimeInterval {
        song.length * Double(index) / Double(Self.count)
    }

    var end: TimeInterval? {
        endsAtNext && index < Self.count - 1 ? song.length * Double(index + 1) / Double(Self.count) : nil
    }

    var title: String {
        index == 0 ? "처음부터" : "\(Endless.timeText(Int(start.rounded())))부터"
    }

    var only: PracticePart {
        var part = self
        part.endsAtNext = true
        return part
    }

    func played(at rate: Double) -> PracticePart {
        var part = self
        part.rate = rate
        return part
    }

    var onlyTitle: String {
        let next = Endless.timeText(Int((song.length * Double(index + 1) / Double(Self.count)).rounded()))
        return "\(Endless.timeText(Int(start.rounded())))~\(next)"
    }

    static func parts(of song: Song, _ difficulty: Difficulty) -> [PracticePart] {
        (0..<count).map { PracticePart(song: song, difficulty: difficulty, index: $0) }
    }
}
