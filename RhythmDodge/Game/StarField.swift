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
    let rises: Bool
    private(set) var travel = 0.0
    private var lastTime: TimeInterval?

    init(count: Int, seed: UInt64, speed: Double = 1, sway: Double = 0, rises: Bool = false) {
        self.speed = speed
        self.sway = sway
        self.rises = rises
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

    func fall(of star: Star) -> Double {
        star.start + travel * star.depth
    }

    func position(of star: Star, in size: CGSize) -> CGPoint {
        let fallen = fall(of: star)
        let part = fallen.truncatingRemainder(dividingBy: 1)
        return CGPoint(
            x: (star.x + sway * sin(4 * .pi * fallen)) * size.width,
            y: (rises ? part : 1 - part) * size.height
        )
    }
}
