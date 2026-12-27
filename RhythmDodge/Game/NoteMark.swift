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
