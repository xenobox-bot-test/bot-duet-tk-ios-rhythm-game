import Foundation

enum PlayerTint: String, CaseIterable, Identifiable, Sendable {
    case white
    case sky
    case mint
    case gold
    case violet
    case pink

    var id: String { rawValue }

    var title: String {
        switch self {
        case .white: "하양"
        case .sky: "하늘"
        case .mint: "민트"
        case .gold: "금색"
        case .violet: "보라"
        case .pink: "분홍"
        }
    }

    var hue: Double? {
        switch self {
        case .white: nil
        case .sky: 0.56
        case .mint: 0.42
        case .gold: 0.13
        case .violet: 0.76
        case .pink: 0.89
        }
    }

    var target: Int {
        switch self {
        case .white: 0
        case .sky: 1
        case .mint: 3
        case .gold: 5
        case .violet: 8
        case .pink: 11
        }
    }

    func isUnlocked(by achievementCount: Int) -> Bool {
        achievementCount >= target
    }

    static func hint(for achievementCount: Int) -> String {
        guard let next = allCases.first(where: { !$0.isUnlocked(by: achievementCount) }) else {
            return "모든 색을 열었어요"
        }
        return "업적 \(next.target - achievementCount)개를 더 모으면 \(next.title) 색이 열려요"
    }
}
