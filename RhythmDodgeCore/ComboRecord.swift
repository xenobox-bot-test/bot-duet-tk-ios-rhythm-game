import Foundation

struct ComboRecord: Equatable, Sendable {
    static let text = "내 최대 콤보를 넘었어요!"

    private(set) var best: Int?

    init(best: Int? = nil) {
        self.best = best.flatMap { $0 >= ScoreBoard.notableCombo ? $0 : nil }
    }

    mutating func breaks(at combo: Int) -> Bool {
        guard let best, combo > best else {
            return false
        }
        self.best = nil
        return true
    }
}
