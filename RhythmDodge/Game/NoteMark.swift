import CoreGraphics

enum NoteMark {
    static func cross(reach: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -reach, y: -reach))
        path.addLine(to: CGPoint(x: reach, y: reach))
        path.move(to: CGPoint(x: -reach, y: reach))
        path.addLine(to: CGPoint(x: reach, y: -reach))
        return path
    }

    static func heart(radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: -radius))
        path.addCurve(
            to: CGPoint(x: 0, y: radius * 0.5),
            control1: CGPoint(x: radius * 1.6, y: radius * 0.1),
            control2: CGPoint(x: radius * 0.7, y: radius * 1.5)
        )
        path.addCurve(
            to: CGPoint(x: 0, y: -radius),
            control1: CGPoint(x: -radius * 0.7, y: radius * 1.5),
            control2: CGPoint(x: -radius * 1.6, y: radius * 0.1)
        )
        path.closeSubpath()
        return path
    }

    static func bolt(radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: [
            CGPoint(x: radius * 0.25, y: radius),
            CGPoint(x: -radius * 0.65, y: -radius * 0.15),
            CGPoint(x: -radius * 0.05, y: -radius * 0.15),
            CGPoint(x: -radius * 0.25, y: -radius),
            CGPoint(x: radius * 0.65, y: radius * 0.15),
            CGPoint(x: radius * 0.05, y: radius * 0.15)
        ])
        path.closeSubpath()
        return path
    }

    static func shield(radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: radius))
        path.addLine(to: CGPoint(x: radius * 0.85, y: radius * 0.6))
        path.addQuadCurve(to: CGPoint(x: 0, y: -radius), control: CGPoint(x: radius * 0.85, y: -radius * 0.5))
        path.addQuadCurve(to: CGPoint(x: -radius * 0.85, y: radius * 0.6), control: CGPoint(x: -radius * 0.85, y: -radius * 0.5))
        path.closeSubpath()
        return path
    }
}
