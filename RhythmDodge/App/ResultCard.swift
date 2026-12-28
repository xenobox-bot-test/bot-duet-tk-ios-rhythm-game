import SwiftUI
import UIKit

enum CardImage {
    @MainActor
    static func draw(_ content: some View, scale: CGFloat) -> UIImage? {
        let renderer = ImageRenderer(content: content)
        var image: UIImage?
        renderer.render(rasterizationScale: scale) { size, draw in
            guard let context = CGContext(
                data: nil,
                width: Int((size.width * scale).rounded()),
                height: Int((size.height * scale).rounded()),
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            ) else {
                return
            }
            context.scaleBy(x: scale, y: scale)
            draw(context)
            image = context.makeImage().map { UIImage(cgImage: $0, scale: scale, orientation: .up) }
        }
        return image
    }
}

struct ResultCard: View {
    static let size = CGSize(width: 360, height: 450)

    let result: GameResult
    let skin: PlayerSkin

    private var color: Color {
        Color(hue: result.song.hue, saturation: 0.78, brightness: 0.95)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Rhythm Dodge")
                    .font(.headline)
                Spacer()
                Path(skin.path)
                    .applying(CGAffineTransform(translationX: 26, y: 26).scaledBy(x: 1, y: -1))
                    .fill(color)
                    .frame(width: 52, height: 52)
            }
            Spacer()
            Text(result.rank.rawValue)
                .font(.system(size: 120, weight: .black, design: .rounded))
                .foregroundStyle(color)
            Text(result.board.score, format: .number)
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .monospacedDigit()
            if let badge = result.comboBadge {
                Text(badge.rawValue)
                    .font(.headline)
                    .foregroundStyle(.yellow)
                    .padding(.top, 6)
            }
            Spacer()
            VStack(spacing: 6) {
                Text(result.song.title)
                    .font(.title2.bold())
                Text(result.cardDetail)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(28)
        .frame(width: Self.size.width, height: Self.size.height)
        .foregroundStyle(.white)
        .background {
            LinearGradient(
                colors: [Color(hue: result.song.hue, saturation: 0.7, brightness: 0.35), .black],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    @MainActor
    static func image(for result: GameResult, skin: PlayerSkin, scale: CGFloat = 3) -> UIImage? {
        CardImage.draw(ResultCard(result: result, skin: skin), scale: scale)
    }
}
