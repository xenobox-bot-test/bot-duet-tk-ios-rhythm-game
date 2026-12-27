struct RankOverview: Equatable, Sendable {
    let ranks: [GameResult.Rank?]

    var clears: Int {
        ranks.compactMap { $0 }.count
    }

    var spokenText: String {
        zip(Difficulty.allCases, ranks)
            .map { difficulty, rank in
                "\(difficulty.title) \(rank.map { "\($0.rawValue)등급" } ?? "아직 못 깸")"
            }
            .joined(separator: ", ")
    }

    static func progressText(for overviews: [RankOverview]) -> String {
        let clears = overviews.map(\.clears).reduce(0, +)
        let total = overviews.map(\.ranks.count).reduce(0, +)
        return "클리어 \(clears)/\(total)"
    }
}
