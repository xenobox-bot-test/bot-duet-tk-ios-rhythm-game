struct SongTrend: Equatable, Sendable {
    static let limit = 10
    static let shownCount = 3

    let accuracies: [Double]

    init?(accuracies: [Double]) {
        guard accuracies.count >= Self.shownCount else {
            return nil
        }
        self.accuracies = accuracies
    }

    var points: Int {
        guard let first = accuracies.first, let last = accuracies.last else {
            return 0
        }
        return Int(((last - first) * 100).rounded())
    }

    var text: String {
        let span = "최근 \(accuracies.count)판 사이 정확도가"
        if points == 0 {
            return "\(span) 비슷해요"
        }
        return "\(span) \(abs(points))%p \(points > 0 ? "올랐어요" : "내려갔어요")"
    }
}
