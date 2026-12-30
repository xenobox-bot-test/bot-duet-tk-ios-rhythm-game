enum FirstHint: String, CaseIterable, Sendable {
    case heart
    case shield
    case bolt
    case slide
    case doubleWall
    case longWall

    static let showLimit = 3

    var text: String {
        switch self {
        case .heart: "하트를 치면 체력이 돌아와요"
        case .shield: "방패를 치면 장애물을 한 번 막아요"
        case .bolt: "번개를 치면 피버가 빨리 차요"
        case .slide: "옆에서 미끄러져 오는 장애물이 있어요"
        case .doubleWall: "두 레인이 한꺼번에 막히기도 해요"
        case .longWall: "긴 장애물이 지나는 레인에는 들어가지 마세요"
        }
    }

    static func next(for chart: Chart, shown: [String: Int]) -> FirstHint? {
        allCases.first { shown[$0.rawValue, default: 0] < showLimit && $0.applies(to: chart) }
    }

    private func applies(to chart: Chart) -> Bool {
        switch self {
        case .heart: chart.notes.contains { $0.kind == .heart }
        case .shield: chart.notes.contains { $0.kind == .shield }
        case .bolt: chart.notes.contains { $0.kind == .bolt }
        case .slide: chart.notes.contains { $0.origin != nil }
        case .longWall: chart.notes.contains(where: \.isLongWall)
        case .doubleWall:
            Dictionary(grouping: chart.notes.filter { $0.kind == .obstacle }, by: \.time)
                .contains { $0.value.count > 1 }
        }
    }
}
