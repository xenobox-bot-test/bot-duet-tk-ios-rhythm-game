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

struct DailyStreakStore {
    private static let dayKey = "daily.last-day"
    private static let countKey = "daily.streak"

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
        defaults.set(streak(on: date) + 1, forKey: Self.countKey)
        defaults.set(today.timeIntervalSinceReferenceDate, forKey: Self.dayKey)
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

    private var lastClear: Date? {
        (defaults.object(forKey: Self.dayKey) as? Double).map(Date.init(timeIntervalSinceReferenceDate:))
    }
}
