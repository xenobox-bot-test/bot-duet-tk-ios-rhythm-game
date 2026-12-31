import Foundation

struct Firework: Equatable, Sendable {
    static let sparks = 12
    static let duration: TimeInterval = 0.9
    static let mostBursts = 4
    static let holidayBursts = 3

    let x: Double
    let y: Double
    let reach: Double
    let hue: Double
    let delay: TimeInterval

    static func show(combo: Int, isHoliday: Bool) -> [Firework] {
        guard combo > 0 else {
            return []
        }
        let earned = min(1 + combo / 100, mostBursts)
        let count = earned + (isHoliday ? holidayBursts : 0)
        var generator = SeededGenerator(seed: UInt64(combo))
        return (0..<count).map { index in
            Firework(
                x: (Double(index) + .random(in: 0.3...0.7, using: &generator)) / Double(count),
                y: .random(in: 0.62...0.86, using: &generator),
                reach: .random(in: 0.14...0.24, using: &generator),
                hue: .random(in: 0..<1, using: &generator),
                delay: Double(index) * 0.15
            )
        }
    }

    static func finale(isPerfect: Bool, isHoliday: Bool) -> [Firework] {
        show(combo: isPerfect ? 300 : 100, isHoliday: isHoliday)
    }

    static func angle(ofSpark index: Int) -> Double {
        2 * .pi * Double(index) / Double(sparks)
    }
}
