import SwiftUI
import UIKit

struct PlayerCard: View {
    static let size = CGSize(width: 360, height: 450)

    let summary: PlayerSummary
    let skin: PlayerSkin
    let tint: PlayerTint

    private var color: Color {
        Color(uiColor: tint.strokeColor)
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("Rhythm Dodge")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
            Path(skin.path)
                .applying(CGAffineTransform(translationX: 60, y: 60).scaledBy(x: 2.3, y: -2.3))
                .fill(Color(uiColor: tint.fillColor))
                .frame(width: 120, height: 120)
            Text("레벨 \(summary.level.number)")
                .font(.system(size: 52, weight: .black, design: .rounded))
                .foregroundStyle(color)
            Text(summary.level.title)
                .font(.title3.bold())
            Spacer()
            VStack(spacing: 10) {
                ForEach(summary.items, id: \.title) { item in
                    HStack {
                        Text(item.title)
                            .foregroundStyle(.white.opacity(0.7))
                        Spacer()
                        Text(item.value)
                            .bold()
                            .monospacedDigit()
                    }
                }
            }
        }
        .padding(28)
        .frame(width: Self.size.width, height: Self.size.height)
        .foregroundStyle(.white)
        .background {
            LinearGradient(
                colors: [Color(hue: tint.hue ?? 0.51, saturation: 0.7, brightness: 0.35), .black],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    @MainActor
    static func image(for summary: PlayerSummary, skin: PlayerSkin, tint: PlayerTint, scale: CGFloat = 3) -> UIImage? {
        CardImage.draw(PlayerCard(summary: summary, skin: skin, tint: tint), scale: scale)
    }
}
