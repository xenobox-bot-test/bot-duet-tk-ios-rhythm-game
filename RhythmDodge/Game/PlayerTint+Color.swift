import SwiftUI
import UIKit

extension PlayerTint {
    var fillColor: UIColor {
        fillColor(atBeat: 0)
    }

    var strokeColor: UIColor {
        strokeColor(atBeat: 0)
    }

    func fillColor(atBeat beat: Double) -> UIColor {
        hue(atBeat: beat).map(Self.fill) ?? .white
    }

    func strokeColor(atBeat beat: Double) -> UIColor {
        hue(atBeat: beat).map { UIColor(hue: $0, saturation: 0.85, brightness: 1, alpha: 1) }
            ?? UIColor(red: 0.20, green: 0.90, blue: 0.95, alpha: 1)
    }

    var fillStyle: AnyShapeStyle {
        guard changesColor else {
            return AnyShapeStyle(Color(uiColor: fillColor))
        }
        let colors = stride(from: 0.0, through: 0.9, by: 0.15).map { Color(uiColor: Self.fill(hue: $0)) }
        return AnyShapeStyle(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
    }

    private static func fill(hue: Double) -> UIColor {
        UIColor(hue: hue, saturation: 0.45, brightness: 1, alpha: 1)
    }
}
