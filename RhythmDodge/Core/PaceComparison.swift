struct PaceComparison: Equatable, Sendable {
    static let minimumSteps = 5

    let current: [Int]
    let best: [Int]

    init?(current: ScorePace, best: ScorePace?) {
        guard let best, min(current.scores.count, best.scores.count) >= Self.minimumSteps else {
            return nil
        }
        self.current = current.scores
        self.best = best.scores
    }

    static func percent(ofStep index: Int) -> Int {
        (index + 1) * 100 / ScorePace.steps
    }

    var text: String {
        let leads = zip(current, best).map { $0 - $1 }
        guard let widest = leads.indices.max(by: { abs(leads[$0]) < abs(leads[$1]) }), leads[widest] != 0 else {
            return "최고 기록과 똑같이 갔어요"
        }
        let gap = abs(leads[widest]).formatted()
        let place = "곡의 \(Self.percent(ofStep: widest))%에서"
        return leads[widest] > 0 ? "\(place) \(gap)점까지 앞섰어요" : "\(place) \(gap)점까지 뒤졌어요"
    }
}
