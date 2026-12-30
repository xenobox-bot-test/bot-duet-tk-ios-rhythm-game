import Foundation

struct MistakeMap: Codable, Equatable, Sendable {
    static let steps = PracticePart.count * 4
    static let memory = 0.8
    static let minimumWeight = 2.5

    private(set) var weights = Array(repeating: 0.0, count: MistakeMap.steps)

    var isUsable: Bool {
        weights.count == Self.steps && weights.allSatisfy { $0.isFinite && $0 >= 0 }
    }

    mutating func add(_ times: [TimeInterval], in length: TimeInterval) {
        weights = weights.map { $0 * Self.memory }
        guard length > 0 else {
            return
        }
        for time in times {
            let step = Int(min(max(time / length, 0), 1) * Double(Self.steps))
            weights[min(step, Self.steps - 1)] += 1
        }
    }

    var levels: [Double] {
        let highest = max(weights.max() ?? 0, 1)
        return weights.map { $0 / highest }
    }

    var hardestPart: Int? {
        let size = Self.steps / PracticePart.count
        let sums = (0..<PracticePart.count).map { part in
            weights[(part * size)..<((part + 1) * size)].reduce(0, +)
        }
        guard let highest = sums.max(), highest >= Self.minimumWeight else {
            return nil
        }
        return sums.firstIndex(of: highest)
    }
}
