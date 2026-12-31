import Foundation

struct Comeback: Equatable, Sendable {
    static let goal = ScoreBoard.notableCombo

    private(set) var lost: Int?

    mutating func reaches(from old: Int, to new: Int) -> Bool {
        if let combo = ScoreBoard.lostCombo(from: old, to: new) {
            lost = max(lost ?? 0, combo)
        }
        guard lost != nil, new >= Self.goal else {
            return false
        }
        lost = nil
        return true
    }

    static var text: String {
        "\(goal) 콤보로 돌아왔어요!"
    }
}
