import Foundation

enum DayPart: String, CaseIterable, Identifiable, Sendable {
    case dawn
    case morning
    case afternoon
    case evening

    static let shownPlays = 3

    var id: Self { self }

    init(date: Date, calendar: Calendar = DailyChallenge.calendar) {
        self = switch calendar.component(.hour, from: date) {
        case 0..<6: .dawn
        case 6..<12: .morning
        case 12..<18: .afternoon
        default: .evening
        }
    }

    var title: String {
        switch self {
        case .dawn: "새벽"
        case .morning: "아침"
        case .afternoon: "오후"
        case .evening: "저녁"
        }
    }

    var icon: String {
        switch self {
        case .dawn: "moon.zzz.fill"
        case .morning: "sunrise.fill"
        case .afternoon: "sun.max.fill"
        case .evening: "moon.stars.fill"
        }
    }

    var hours: String {
        switch self {
        case .dawn: "0~6시"
        case .morning: "6~12시"
        case .afternoon: "12~18시"
        case .evening: "18~24시"
        }
    }
}

struct DayRhythm: Equatable, Sendable {
    struct Part: Identifiable, Equatable, Sendable {
        let part: DayPart
        let plays: Int
        let accuracy: Double

        var id: DayPart { part }
    }

    static let closeGap = 0.01

    let parts: [Part]

    init?(plays: [String: Int], totals: [String: Double]) {
        parts = DayPart.allCases.compactMap { part in
            guard let count = plays[part.rawValue], count >= DayPart.shownPlays else {
                return nil
            }
            return Part(part: part, plays: count, accuracy: (totals[part.rawValue] ?? 0) / Double(count))
        }
        guard parts.count > 1 else {
            return nil
        }
    }

    var text: String {
        let sorted = parts.sorted { $0.accuracy > $1.accuracy }
        guard sorted[0].accuracy - sorted[1].accuracy >= Self.closeGap else {
            return "언제 해도 비슷하게 잘 쳐요"
        }
        return "\(sorted[0].part.title)에 가장 잘 쳐요"
    }
}
