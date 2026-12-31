import CoreGraphics

struct HolidayHat: Equatable, Sendable {
    static let height: CGFloat = 18
    static let halfWidth: CGFloat = 10
    static let overlap: CGFloat = 4

    let hue: Double
    let saturation: Double
    let brightness: Double
    let trimHue: Double
    let trimSaturation: Double
    let hasBrim: Bool

    static var cone: CGPath {
        let path = CGMutablePath()
        path.addLines(between: [
            CGPoint(x: -halfWidth, y: 0),
            CGPoint(x: 0, y: height),
            CGPoint(x: halfWidth, y: 0)
        ])
        path.closeSubpath()
        return path
    }

    var trim: CGPath {
        let path = CGMutablePath()
        let reach = Self.halfWidth + (hasBrim ? 6 : 1)
        path.addRoundedRect(
            in: CGRect(x: -reach, y: -2, width: reach * 2, height: 4),
            cornerWidth: 2,
            cornerHeight: 2
        )
        if !hasBrim {
            path.addEllipse(in: CGRect(x: -3, y: Self.height - 3, width: 6, height: 6))
        }
        return path
    }

    static func restingHeight(on skin: PlayerSkin) -> CGFloat {
        skin.path.boundingBox.maxY - overlap
    }
}

extension Holiday {
    var hat: HolidayHat {
        switch self {
        case .newYear: partyHat(hue: 0.13, trimHue: 0, trimSaturation: 0.8)
        case .childrensDay: partyHat(hue: 0.55, trimHue: 0.13, trimSaturation: 0.8)
        case .hangulDay: partyHat(hue: 0.6, trimHue: 0, trimSaturation: 0)
        case .halloween: HolidayHat(hue: 0.77, saturation: 0.7, brightness: 0.6, trimHue: 0.08, trimSaturation: 0.9, hasBrim: true)
        case .christmas: partyHat(hue: 0, trimHue: 0, trimSaturation: 0)
        case .newYearsEve: partyHat(hue: 0.85, trimHue: 0.13, trimSaturation: 0.8)
        }
    }

    private func partyHat(hue: Double, trimHue: Double, trimSaturation: Double) -> HolidayHat {
        HolidayHat(hue: hue, saturation: 0.75, brightness: 0.95, trimHue: trimHue, trimSaturation: trimSaturation, hasBrim: false)
    }
}
