import Foundation

struct DailyChallenge: Equatable, Sendable {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        return calendar
    }()

    let day: Int
    let song: Song
    let difficulty: Difficulty
    let rule: DailyRule

    init(date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let number = PlayCalendar.number(of: date, calendar: calendar)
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
        rule = (DailyRule.allCases + [.plain]).randomElement(using: &generator) ?? .plain
    }
}

extension DailyChallenge {
    static func waitText(from date: Date, calendar: Calendar = DailyChallenge.calendar) -> String? {
        let today = calendar.startOfDay(for: date)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) else {
            return nil
        }
        let minutes = Int((tomorrow.timeIntervalSince(date) / 60).rounded(.up))
        guard minutes >= 60 else {
            return "\(max(minutes, 1))분"
        }
        let rest = minutes % 60
        return rest == 0 ? "\(minutes / 60)시간" : "\(minutes / 60)시간 \(rest)분"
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
    private static let keepersKey = "daily.keepers"
    private static let keptDaysKey = "daily.kept-days"
    private static let monthsKey = "daily.months"
    static let historyLength = 7
    static let monthLimit = 12
    static let clearsPerKeeper = 7
    static let keeperLimit = 2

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
        let months = savedMonths ?? Dictionary(recent.map { ($0 / 100, 1) }, uniquingKeysWith: +)
        save(months.merging([day / 100: 1], uniquingKeysWith: +))
        let count = streak(on: date) + 1
        if isKept(on: date) {
            spendKeeper(before: today)
        }
        if count.isMultiple(of: Self.clearsPerKeeper) {
            defaults.set(min(keepers + 1, Self.keeperLimit), forKey: Self.keepersKey)
        }
        defaults.set(count, forKey: Self.countKey)
        defaults.set(day, forKey: Self.dayKey)
    }

    func isCleared(on date: Date) -> Bool {
        lastClear == calendar.startOfDay(for: date)
    }

    func streak(on date: Date) -> Int {
        let today = calendar.startOfDay(for: date)
        guard let lastClear, let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
              lastClear == today || lastClear == yesterday || isKept(on: date) else {
            return 0
        }
        return defaults.integer(forKey: Self.countKey)
    }

    func months(endingOn date: Date) -> [MonthlyRecord] {
        let current = DailyChallenge(date: date, calendar: calendar).day / 100
        let clears = savedMonths ?? [:]
        let past = clears.keys.filter { $0 < current }.sorted(by: >)
        return ([current] + past).map { MonthlyRecord(month: $0, clears: clears[$0] ?? 0) }
    }

    private var savedMonths: [Int: Int]? {
        (defaults.dictionary(forKey: Self.monthsKey) as? [String: Int]).map { saved in
            Dictionary(uniqueKeysWithValues: saved.compactMap { key, count in Int(key).map { ($0, count) } })
        }
    }

    private func save(_ months: [Int: Int]) {
        let kept = months.sorted { $0.key > $1.key }.prefix(Self.monthLimit)
        defaults.set(
            Dictionary(uniqueKeysWithValues: kept.map { (String($0.key), $0.value) }),
            forKey: Self.monthsKey
        )
    }

    var keepers: Int {
        min(max(defaults.integer(forKey: Self.keepersKey), 0), Self.keeperLimit)
    }

    func isKept(on date: Date) -> Bool {
        let today = calendar.startOfDay(for: date)
        return keepers > 0 && lastClear != nil && lastClear == calendar.date(byAdding: .day, value: -2, to: today)
    }

    private func spendKeeper(before today: Date) {
        defaults.set(keepers - 1, forKey: Self.keepersKey)
        guard let missed = calendar.date(byAdding: .day, value: -1, to: today) else {
            return
        }
        let day = DailyChallenge(date: missed, calendar: calendar).day
        defaults.set(Array((keptDays + [day]).suffix(Self.historyLength)), forKey: Self.keptDaysKey)
    }

    private var keptDays: [Int] {
        defaults.array(forKey: Self.keptDaysKey) as? [Int] ?? []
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
              !keptDays.contains(DailyChallenge(date: day, calendar: calendar).day),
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
