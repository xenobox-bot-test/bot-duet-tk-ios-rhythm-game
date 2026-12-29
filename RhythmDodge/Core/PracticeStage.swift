import Foundation

enum PracticeStage: Int, CaseIterable, Sendable {
    case hit
    case hold
    case dodge
    case shield
    case mix

    var title: String {
        switch self {
        case .hit: "박자 치기"
        case .hold: "길게 누르기"
        case .dodge: "장애물 피하기"
        case .shield: "보호막 쓰기"
        case .mix: "함께 해 보기"
        }
    }

    var guide: String {
        switch self {
        case .hit: "노트가 선에 닿는 순간 그 레인을 탭하세요"
        case .hold: "꼬리가 있는 노트는 꼬리가 끝날 때까지 누르고 있으세요"
        case .dodge: "X 블록이 없는 레인을 탭해 옮겨 가세요"
        case .shield: "방패가 그려진 노트를 치면 장애물을 한 번 막아 줘요"
        case .mix: "노트는 치고, X 블록은 피하세요"
        }
    }

    var next: PracticeStage? {
        PracticeStage(rawValue: rawValue + 1)
    }

    var chart: Chart {
        let entries: [(Note.Kind, Lane, TimeInterval)] = switch self {
        case .hit:
            [(.beat, .left, 2.4), (.beat, .center, 3.6), (.beat, .right, 4.8), (.beat, .center, 6)]
        case .hold:
            [(.beat, .left, 2.4), (.beat, .right, 4.6)]
        case .dodge:
            [
                (.obstacle, .center, 2.4),
                (.obstacle, .left, 4), (.obstacle, .center, 4),
                (.obstacle, .center, 5.6), (.obstacle, .right, 5.6)
            ]
        case .shield:
            [
                (.shield, .left, 2.4),
                (.obstacle, .left, 3.8), (.obstacle, .center, 3.8), (.obstacle, .right, 3.8)
            ]
        case .mix:
            [
                (.beat, .left, 2.4), (.obstacle, .left, 3.2),
                (.beat, .right, 4), (.obstacle, .right, 4.8),
                (.beat, .center, 5.6)
            ]
        }
        let notes = entries.enumerated().map { index, entry in
            Note(id: index, kind: entry.0, lane: entry.1, time: entry.2, hold: self == .hold ? 1.2 : 0)
        }
        return Chart(notes: notes, approachTime: 1.8, duration: (notes.last?.endTime ?? 0) + 0.8)
    }

    func isPassed(with board: ScoreBoard) -> Bool {
        switch self {
        case .hit: board.hitCount >= 3
        case .hold: board.completedHolds >= 1
        case .dodge: board.obstacleHits == 0
        case .shield: board.blockedObstacles == 1
        case .mix: board.hitCount >= 2 && board.obstacleHits == 0
        }
    }
}
