enum PracticeSpeed {
    static let rates = [0.6, Chart.slowRate, 0.9, 1]
    static let goodAccuracy = 0.9
    static let allowedHits = 1

    static func isGood(_ board: ScoreBoard) -> Bool {
        board.accuracy >= goodAccuracy && board.obstacleHits <= allowedHits
    }

    static func next(after rate: Double, playedWell: Bool) -> Double? {
        playedWell ? rates.first { $0 > rate } : rates.last { $0 < rate }
    }

    static func name(for rate: Double) -> String {
        rate == 1 ? "원래 속도" : "\(Int((rate * 100).rounded()))%"
    }

    static func title(for rate: Double) -> String {
        rate == 1 ? "원래 속도로" : "\(Int((rate * 100).rounded()))% 속도로"
    }
}
