import CoreGraphics
import Foundation

struct StarField: Equatable, Sendable {
    struct Star: Equatable, Sendable {
        let x: Double
        let start: Double
        let depth: Double
    }

    static let cruiseSpeed = 0.05
    static let feverSpeed = 0.35

    let stars: [Star]
    let speed: Double
    let sway: Double
    private(set) var travel = 0.0
    private var lastTime: TimeInterval?

    init(count: Int, seed: UInt64, speed: Double = 1, sway: Double = 0) {
        self.speed = speed
        self.sway = sway
        var generator = SeededGenerator(seed: seed)
        stars = (0..<count).map { _ in
            Star(
                x: Double.random(in: 0..<1, using: &generator),
                start: Double.random(in: 0..<1, using: &generator),
                depth: Double.random(in: 0.35...1, using: &generator)
            )
        }
    }

    mutating func advance(to time: TimeInterval, isFever: Bool) {
        let elapsed = max(time - (lastTime ?? time), 0)
        lastTime = time
        travel += elapsed * speed * (isFever ? Self.feverSpeed : Self.cruiseSpeed)
    }

    func position(of star: Star, in size: CGSize) -> CGPoint {
        let fallen = star.start + travel * star.depth
        return CGPoint(
            x: (star.x + sway * sin(4 * .pi * fallen)) * size.width,
            y: (1 - fallen.truncatingRemainder(dividingBy: 1)) * size.height
        )
    }
}
