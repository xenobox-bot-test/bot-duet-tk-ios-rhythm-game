import UIKit

extension PlayerTint {
    var fillColor: UIColor {
        hue.map { UIColor(hue: $0, saturation: 0.45, brightness: 1, alpha: 1) } ?? .white
    }

    var strokeColor: UIColor {
        hue.map { UIColor(hue: $0, saturation: 0.85, brightness: 1, alpha: 1) }
            ?? UIColor(red: 0.20, green: 0.90, blue: 0.95, alpha: 1)
    }
}
