import Foundation

struct CleanStreak: Sendable {
    struct Part: Equatable, Sendable {
        let song: String
        let difficulty: Difficulty
        let start: TimeInterval
        var end: TimeInterval?
        var lane: Lane?
        var rate = 1.0
    }

    static let goal = 3

    private(set) var part: Part?
    private(set) var count = 0

    mutating func add(_ board: ScoreBoard, on played: Part) {
        if played != part {
            part = played
            count = 0
        }
        count = board.hitCount > 0 && board.mistakes == 0 ? count + 1 : 0
    }

    static func text(for count: Int, rate: Double) -> String? {
        switch count {
        case ..<1:
            nil
        case 1:
            "실수 없이 끝냈어요 · 한 번 더!"
        case ..<goal:
            "실수 없이 \(count)번 연속"
        default:
            rate < 1 ? "\(count)번 연속 성공! 더 빠르게 해 볼까요?" : "\(count)번 연속 성공! 처음부터 도전해 볼까요?"
        }
    }
}
