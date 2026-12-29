import Foundation

enum MonthlyMedal: Int, CaseIterable, Identifiable, Sendable {
    case bronze = 5
    case silver = 12
    case gold = 20

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .bronze: "동메달"
        case .silver: "은메달"
        case .gold: "금메달"
        }
    }

    static func earned(for clears: Int) -> MonthlyMedal? {
        allCases.last { clears >= $0.rawValue }
    }

    static func next(for clears: Int) -> MonthlyMedal? {
        allCases.first { clears < $0.rawValue }
    }
}

struct MonthlyRecord: Equatable, Identifiable, Sendable {
    let month: Int
    let clears: Int

    var id: Int { month }

    var medal: MonthlyMedal? {
        MonthlyMedal.earned(for: clears)
    }

    var title: String {
        "\(month / 100)년 \(month % 100)월"
    }

    var progressText: String {
        guard let next = MonthlyMedal.next(for: clears) else {
            return "\(clears)일 깼어요. 가장 높은 메달이에요"
        }
        return "\(clears)일 깼어요. \(next.title)까지 \(next.rawValue - clears)일"
    }

    var resultText: String {
        "\(clears)일 · \(medal?.title ?? "메달 없음")"
    }
}
