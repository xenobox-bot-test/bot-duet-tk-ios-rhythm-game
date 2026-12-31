import Foundation

struct FeverLeft: Equatable, Sendable {
    static let step: TimeInterval = 0.25

    let left: TimeInterval

    init?(board: ScoreBoard, at time: TimeInterval) {
        guard let end = board.feverEnd, time < end else {
            return nil
        }
        left = ((end - time) / Self.step).rounded(.up) * Self.step
    }

    var ratio: Double {
        min(left / ScoreBoard.feverDuration, 1)
    }

    var seconds: Int {
        Int(left.rounded(.up))
    }

    var spokenText: String {
        "점수 두 배, \(seconds)초 남음"
    }
}
