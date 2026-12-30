struct PlayerAura: Equatable, Sendable {
    static let hidden = PlayerAura(radius: 0, opacity: 0)

    let radius: Double
    let opacity: Double

    init(multiplier: Int, isFever: Bool) {
        let level = isFever ? 4 : max(multiplier - 1, 0)
        self.init(
            radius: level == 0 ? 0 : 44 + 10 * Double(level),
            opacity: level == 0 ? 0 : 0.3 + 0.12 * Double(level)
        )
    }

    private init(radius: Double, opacity: Double) {
        self.radius = radius
        self.opacity = opacity
    }

    func scaled(by beat: Double) -> Double {
        radius * (1 + 0.2 * beat)
    }
}
