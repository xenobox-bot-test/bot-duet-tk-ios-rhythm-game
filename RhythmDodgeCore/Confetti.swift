import Foundation

struct Confetti: Equatable, Sendable {
    struct Piece: Equatable, Sendable {
        let column: Double
        let delay: TimeInterval
        let fall: TimeInterval
        let sway: Double
        let turns: Double
        let hue: Double
    }

    struct Placement: Equatable, Sendable {
        let x: Double
        let y: Double
        let turn: Double
        let opacity: Double
    }

    static let longestDelay: TimeInterval = 0.8
    static let fallTimes: ClosedRange<TimeInterval> = 1.6...2.4
    static let duration = longestDelay + fallTimes.upperBound

    let pieces: [Piece]

    init(count: Int, seed: UInt64) {
        var generator = SeededGenerator(seed: seed)
        pieces = (0..<max(count, 0)).map { _ in
            Piece(
                column: .random(in: 0...1, using: &generator),
                delay: .random(in: 0...Self.longestDelay, using: &generator),
                fall: .random(in: Self.fallTimes, using: &generator),
                sway: .random(in: -0.06...0.06, using: &generator),
                turns: .random(in: 1...3, using: &generator),
                hue: .random(in: 0..<1, using: &generator)
            )
        }
    }

    static func placement(of piece: Piece, at time: TimeInterval) -> Placement? {
        let progress = (time - piece.delay) / piece.fall
        guard (0..<1).contains(progress) else {
            return nil
        }
        return Placement(
            x: piece.column + piece.sway * sin(progress * 3 * .pi),
            y: -0.05 + 1.1 * progress,
            turn: piece.turns * progress,
            opacity: min((1 - progress) * 4, 1)
        )
    }
}
