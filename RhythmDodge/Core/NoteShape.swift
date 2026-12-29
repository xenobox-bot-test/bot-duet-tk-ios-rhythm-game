import CoreGraphics

enum NoteShape: String, CaseIterable, Codable, Identifiable, Sendable {
    case circle
    case diamond
    case hexagon
    case star

    var id: Self { self }

    var title: String {
        switch self {
        case .circle: "동그라미"
        case .diamond: "마름모"
        case .hexagon: "육각형"
        case .star: "별"
        }
    }

    func path(radius: CGFloat) -> CGPath {
        switch self {
        case .circle:
            CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: nil)
        case .diamond:
            Self.polygon(radii: [1.25], corners: 4, radius: radius)
        case .hexagon:
            Self.polygon(radii: [1.1], corners: 6, radius: radius)
        case .star:
            Self.polygon(radii: [1.35, 0.75], corners: 10, radius: radius)
        }
    }

    private static func polygon(radii: [CGFloat], corners: Int, radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let points = (0..<corners).map { index in
            let reach = radii[index % radii.count] * radius
            let angle = CGFloat.pi / 2 + CGFloat(index) * 2 * .pi / CGFloat(corners)
            return CGPoint(x: cos(angle) * reach, y: sin(angle) * reach)
        }
        path.addLines(between: points)
        path.closeSubpath()
        return path
    }
}
