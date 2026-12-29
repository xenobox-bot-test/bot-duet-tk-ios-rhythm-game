import Foundation

enum Judgement: String, CaseIterable, Codable, Sendable {
    case perfect
    case good
    case miss
}

enum TimingSide: String, Sendable {
    case early
    case late
}

struct JudgementWindow: Equatable, Sendable {
    static let standard = JudgementWindow(perfect: 0.05, good: 0.12)
    static let strict = JudgementWindow(perfect: 0.03, good: 0.08)

    let perfect: TimeInterval
    let good: TimeInterval

    init(perfect: TimeInterval, good: TimeInterval) {
        precondition(perfect > 0 && good >= perfect)
        self.perfect = perfect
        self.good = good
    }

    func judgement(noteTime: TimeInterval, inputTime: TimeInterval) -> Judgement? {
        let offset = inputTime - noteTime
        let distance = Self.rounded(abs(offset))
        if distance <= perfect {
            return .perfect
        }
        if distance <= good {
            return .good
        }
        return offset > 0 ? .miss : nil
    }

    func isExpired(noteTime: TimeInterval, at time: TimeInterval) -> Bool {
        judgement(noteTime: noteTime, inputTime: time) == .miss
    }

    private static func rounded(_ value: TimeInterval) -> TimeInterval {
        (value * 1_000_000).rounded() / 1_000_000
    }
}
