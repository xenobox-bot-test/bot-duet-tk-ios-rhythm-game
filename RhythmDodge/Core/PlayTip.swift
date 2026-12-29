import Foundation

enum PlayTip: CaseIterable, Sendable {
    case dodge
    case hit
    case hold
    case slower
    case faster

    static let minimumWeight = 10

    var text: String {
        switch self {
        case .dodge: "X 블록이 보이면 다음 노트가 있는 레인으로 미리 옮겨 가세요"
        case .hit: "노트가 몰려 보이면 설정에서 노트 속도를 올려 보세요"
        case .hold: "꼬리가 있는 노트는 꼬리가 끝날 때까지 떼지 마세요"
        case .slower: "조금 서두르고 있어요. 노트가 선에 닿을 때까지 기다려 보세요"
        case .faster: "조금 늦고 있어요. 설정에서 박자마다 똑딱 소리를 켜고 따라 쳐 보세요"
        }
    }

    static func best(for board: ScoreBoard) -> PlayTip? {
        allCases
            .map { (tip: $0, weight: $0.weight(in: board)) }
            .filter { $0.weight >= minimumWeight }
            .max { $0.weight < $1.weight }?
            .tip
    }

    private func weight(in board: ScoreBoard) -> Int {
        switch self {
        case .dodge: board.obstacleHits * 20
        case .hit: board.count(of: .miss) * 8
        case .hold: board.brokenHolds * 12
        case .slower: max(board.earlyCount - board.lateCount, 0) * 2
        case .faster: max(board.lateCount - board.earlyCount, 0) * 2
        }
    }
}
