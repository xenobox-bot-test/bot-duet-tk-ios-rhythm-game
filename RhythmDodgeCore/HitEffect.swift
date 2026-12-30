import CoreGraphics

enum HitEffect: String, CaseIterable, Codable, Identifiable, Sendable {
    case ring
    case spark
    case star
    case off

    var id: Self { self }

    var title: String {
        switch self {
        case .ring: "고리"
        case .spark: "불꽃"
        case .star: "별"
        case .off: "없음"
        }
    }

    func pieceCount(for judgement: Judgement) -> Int {
        switch (self, judgement) {
        case (_, .miss), (.ring, _), (.off, _): 0
        case (.spark, .perfect): 12
        case (.spark, .good): 7
        case (.star, .perfect): 6
        case (.star, .good): 3
        }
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
