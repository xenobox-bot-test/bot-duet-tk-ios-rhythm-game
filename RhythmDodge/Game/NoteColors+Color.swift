import SpriteKit
import SwiftUI

extension NoteColors.Tone {
    var skColor: SKColor {
        SKColor(red: red, green: green, blue: blue, alpha: 1)
    }

    var color: Color {
        Color(red: red, green: green, blue: blue)
    }
}
