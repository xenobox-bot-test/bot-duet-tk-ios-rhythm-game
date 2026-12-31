import CoreGraphics

enum HitEffect: String, CaseIterable, Codable, Identifiable, Sendable {
    case ring
    case spark
    case star
    case heart
    case petal
    case off

    var id: Self { self }

    var title: String {
        switch self {
        case .ring: "고리"
        case .spark: "불꽃"
        case .star: "별"
        case .heart: "하트"
        case .petal: "꽃잎"
        case .off: "없음"
        }
    }

    func pieceCount(for judgement: Judgement) -> Int {
        switch (self, judgement) {
        case (_, .miss), (.ring, _), (.off, _): 0
        case (.spark, .perfect): 12
        case (.spark, .good): 7
        case (.star, .perfect), (.heart, .perfect): 6
        case (.star, .good), (.heart, .good): 3
        case (.petal, .perfect): 8
        case (.petal, .good): 5
        }
    }

    var piecePath: CGPath {
        switch self {
        case .ring, .spark, .off:
            return CGPath(ellipseIn: CGRect(x: -3.5, y: -3.5, width: 7, height: 7), transform: nil)
        case .star:
            return Self.starPath(radius: 9)
        case .heart:
            var transform = CGAffineTransform(scaleX: 0.4, y: 0.4)
            return PlayerSkin.heart.path.copy(using: &transform) ?? PlayerSkin.heart.path
        case .petal:
            return CGPath(ellipseIn: CGRect(x: -9, y: -4.5, width: 18, height: 9), transform: nil)
        }
    }

    func rotation(toward direction: CGVector) -> CGFloat {
        self == .petal ? atan2(direction.dy, direction.dx) : 0
    }

    static func directions(count: Int) -> [CGVector] {
        (0..<count).map { index in
            let angle = CGFloat.pi / 2 + 2 * CGFloat.pi * CGFloat(index) / CGFloat(count)
            return CGVector(dx: cos(angle), dy: sin(angle))
        }
    }

    static func starPath(radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        for (index, direction) in directions(count: 10).enumerated() {
            let reach = index.isMultiple(of: 2) ? radius : radius * 0.45
            let point = CGPoint(x: direction.dx * reach, y: direction.dy * reach)
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}
