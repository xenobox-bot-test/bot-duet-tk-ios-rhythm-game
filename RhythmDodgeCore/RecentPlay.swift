import Foundation

struct RecentPlay: Codable, Equatable, Sendable {
    static let limit = 10

    let title: String
    let score: Int
    let accuracy: Double
    let rank: String
    let date: Date

    init(_ result: GameResult, on date: Date) {
        title = result.subtitle
        score = result.board.score
        accuracy = result.board.accuracy
        rank = result.rank.rawValue
        self.date = date
    }

    var detail: String {
        "\(score.formatted())점 · 정확도 \(accuracy.formatted(.percent.precision(.fractionLength(1))))"
    }
}
