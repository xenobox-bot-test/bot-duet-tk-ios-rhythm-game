enum WeeklyGoal: Int, CaseIterable, Codable, Identifiable, Sendable {
    case off = 0
    case two = 2
    case three = 3
    case five = 5
    case everyDay = 7

    var id: Self { self }

    var title: String {
        switch self {
        case .off: "없음"
        case .everyDay: "날마다"
        default: "\(rawValue)일"
        }
    }

    func isReached(in calendar: PlayCalendar) -> Bool {
        self != .off && calendar.activeDaysThisWeek >= rawValue
    }

    func text(for calendar: PlayCalendar) -> String? {
        guard self != .off else {
            return nil
        }
        let days = calendar.activeDaysThisWeek
        guard days < rawValue else {
            return "이번 주 목표 달성 · \(days)일 플레이"
        }
        let left = rawValue - days
        let hint = left > calendar.openDaysThisWeek ? "일요일부터 다시 시작해요" : "\(left)일 더 하면 달성"
        return "이번 주 \(days)/\(rawValue)일 · \(hint)"
    }
}
