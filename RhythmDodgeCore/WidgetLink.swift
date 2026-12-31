import Foundation

enum WidgetDays {
    static let count = 7

    static func dates(from now: Date, calendar: Calendar = DailyChallenge.calendar) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return [now] + (1..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }
}

enum WidgetLink: String, CaseIterable, Sendable {
    case daily
    case weekly
    case pick

    private static let scheme = "rhythmdodge"

    var url: URL? {
        URL(string: "\(Self.scheme)://\(rawValue)")
    }

    init?(url: URL) {
        guard url.scheme == Self.scheme, let host = url.host() else {
            return nil
        }
        self.init(rawValue: host)
    }
}
