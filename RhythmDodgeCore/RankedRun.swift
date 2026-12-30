import Foundation

struct RankedRun: Codable, Equatable, Sendable {
    static let limit = 5

    let score: Int
    let rank: String
    let date: Date?

    static func insert(_ run: RankedRun, into runs: [RankedRun]) -> (runs: [RankedRun], place: Int?) {
        let index = runs.firstIndex { $0.score < run.score } ?? runs.count
        var updated = runs
        updated.insert(run, at: index)
        return (Array(updated.prefix(limit)), index < limit ? index + 1 : nil)
    }
}
