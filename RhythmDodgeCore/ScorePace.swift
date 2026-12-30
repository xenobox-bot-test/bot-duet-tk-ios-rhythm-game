struct ScorePace: Codable, Equatable, Sendable {
    static let steps = 50

    private(set) var scores: [Int] = []

    mutating func record(score: Int, progress: Double) {
        let reached = min(Int(progress * Double(Self.steps)), Self.steps)
        while scores.count < reached {
            scores.append(score)
        }
    }

    func score(at progress: Double) -> Int? {
        let index = Int(progress * Double(Self.steps)) - 1
        return scores.indices.contains(index) ? scores[index] : nil
    }
}
