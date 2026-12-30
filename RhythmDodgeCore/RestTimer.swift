import Foundation

struct RestTimer: Equatable, Sendable {
    static let interval: TimeInterval = 30 * 60
    static let breakLength: TimeInterval = 10 * 60

    private var played: TimeInterval = 0
    private var reminders = 0
    private var lastEnd: Date?

    mutating func add(seconds: TimeInterval, endingAt date: Date) -> Int? {
        let seconds = max(seconds, 0)
        if let lastEnd, date.timeIntervalSince(lastEnd) - seconds >= Self.breakLength {
            played = 0
            reminders = 0
        }
        lastEnd = date
        played += seconds
        let reached = Int(played / Self.interval)
        guard reached > reminders else {
            return nil
        }
        reminders = reached
        return reached * Int(Self.interval / 60)
    }

    static func text(minutes: Int) -> String {
        "쉬지 않고 \(minutes)분 넘게 했어요. 눈과 손을 잠깐 쉬어 주세요"
    }
}
