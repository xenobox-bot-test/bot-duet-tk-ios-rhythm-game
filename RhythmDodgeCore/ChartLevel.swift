import Foundation

extension Chart {
    static let levelScale = 3.0
    static let wallWeight = 0.5

    var level: Int {
        guard let first = notes.first?.time, let last = notes.last?.time, last > first, approachTime > 0 else {
            return 1
        }
        let weight = notes.reduce(0.0) { $0 + ($1.kind.isHittable ? 1 : Self.wallWeight) }
        let density = weight / (last - first)
        return max(Int((density / approachTime.squareRoot() * Self.levelScale).rounded()), 1)
    }
}
