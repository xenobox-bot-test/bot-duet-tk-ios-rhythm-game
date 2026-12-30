import Foundation

struct TipFix: Equatable, Sendable {
    let title: String
    let doneText: String
    let settings: GameSettings
}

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
        case .hit: "노트가 몰려 보이면 노트 속도를 올려 보세요"
        case .hold: "꼬리가 있는 노트는 꼬리가 끝날 때까지 떼지 마세요"
        case .slower: "조금 서두르고 있어요. 노트가 선에 닿을 때까지 기다려 보세요"
        case .faster: "조금 늦고 있어요. 박자마다 나는 똑딱 소리를 따라 쳐 보세요"
        }
    }

    static func best(for board: ScoreBoard) -> PlayTip? {
        allCases
            .map { (tip: $0, weight: $0.weight(in: board)) }
            .filter { $0.weight >= minimumWeight }
            .max { $0.weight < $1.weight }?
            .tip
    }

    func fix(in settings: GameSettings) -> TipFix? {
        var changed = settings
        let title: String
        let doneText: String
        switch self {
        case .dodge:
            guard settings.playsEffects, !settings.warnsBySound else {
                return nil
            }
            changed.warnsBySound = true
            title = "장애물 소리 켜기"
            doneText = "다음 판부터 장애물이 오면 소리가 나요"
        case .hit:
            guard let faster = settings.noteSpeed.next else {
                return nil
            }
            changed.noteSpeed = faster
            title = "노트 속도 \(faster.title)로 올리기"
            doneText = "다음 판부터 \(faster.title)로 나와요"
        case .hold:
            return nil
        case .slower:
            guard !settings.hidesNotes, !settings.showsTimingRing else {
                return nil
            }
            changed.showsTimingRing = true
            title = "타이밍 고리 켜기"
            doneText = "다음 판부터 고리가 나와요. 가장 작아질 때 치세요"
        case .faster:
            guard settings.playsEffects, !settings.ticksOnBeats else {
                return nil
            }
            changed.ticksOnBeats = true
            title = "똑딱 소리 켜기"
            doneText = "다음 판부터 똑딱 소리가 나요"
        }
        return TipFix(title: title, doneText: doneText, settings: changed)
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
