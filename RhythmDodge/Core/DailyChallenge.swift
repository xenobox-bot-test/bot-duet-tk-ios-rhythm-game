import Foundation

struct DailyChallenge: Equatable, Sendable {
    static let calendar = Calendar(identifier: .gregorian)

    let day: Int
    let song: Song
    let difficulty: Difficulty

    init(date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let number = (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
        var generator = SeededGenerator(seed: UInt64(number))
        day = number
        difficulty = [.normal, .normal, .hard].randomElement(using: &generator) ?? .normal
        song = Song(
            id: "daily-\(number)",
            title: "오늘의 도전",
            beatsPerMinute: Double(Int.random(in: 52...70, using: &generator) * 2),
            beatCount: 80,
            seed: generator.next(),
            hue: Double.random(in: 0..<1, using: &generator)
        )
    }
}

struct DailyMark: Equatable, Sendable {
    let day: Int
    let isCleared: Bool
}

struct DailyStreakStore {
    private static let legacyDayKey = "daily.last-day"
    private static let dayKey = "daily.last-day-number"
    private static let countKey = "daily.streak"
    private static let historyKey = "daily.history"
    static let historyLength = 7

    private let defaults: UserDefaults
    private let calendar: Calendar

    init(defaults: UserDefaults = .standard, calendar: Calendar = DailyChallenge.calendar) {
        self.defaults = defaults
        self.calendar = calendar
    }

    func recordClear(on date: Date) {
        let today = calendar.startOfDay(for: date)
        guard lastClear != today else {
            return
        }
        let recent = recentDays(endingOn: date).filter(\.isCleared).map(\.day)
        let day = DailyChallenge(date: date, calendar: calendar).day
        defaults.set(recent + [day], forKey: Self.historyKey)
        defaults.set(streak(on: date) + 1, forKey: Self.countKey)
        defaults.set(day, forKey: Self.dayKey)
    }

    func isCleared(on date: Date) -> Bool {
        lastClear == calendar.startOfDay(for: date)
    }

    func streak(on date: Date) -> Int {
        let today = calendar.startOfDay(for: date)
        guard let lastClear, let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
              lastClear == today || lastClear == yesterday else {
            return 0
        }
        return defaults.integer(forKey: Self.countKey)
    }

    func recentDays(endingOn date: Date) -> [DailyMark] {
        let today = calendar.startOfDay(for: date)
        let history = Set(defaults.array(forKey: Self.historyKey) as? [Int] ?? [])
        return (0..<Self.historyLength).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today).map { date in
                let day = DailyChallenge(date: date, calendar: calendar).day
                return DailyMark(day: day, isCleared: history.contains(day) || isInLastStreak(date))
            }
        }
    }

    private func isInLastStreak(_ day: Date) -> Bool {
        guard let lastClear, day <= lastClear,
              let distance = calendar.dateComponents([.day], from: day, to: lastClear).day else {
            return false
        }
        return distance < defaults.integer(forKey: Self.countKey)
    }

    private var lastClear: Date? {
        if let day = defaults.object(forKey: Self.dayKey) as? Int {
            let parts = DateComponents(year: day / 10_000, month: day / 100 % 100, day: day % 100)
            return calendar.date(from: parts).map { calendar.startOfDay(for: $0) }
        }
        return (defaults.object(forKey: Self.legacyDayKey) as? Double)
            .map { calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: $0)) }
    }
}
