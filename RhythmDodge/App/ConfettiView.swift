import SwiftUI

struct ConfettiView: View {
    private static let pieceSize = CGSize(width: 8, height: 13)

    let confetti: Confetti
    @State private var start = Date.now
    @State private var isFinished = false

    var body: some View {
        if !isFinished {
            TimelineView(.animation) { context in
                let time = context.date.timeIntervalSince(start)
                Canvas { canvas, size in
                    for piece in confetti.pieces {
                        draw(piece, at: time, in: size, on: canvas)
                    }
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task {
                try? await Task.sleep(for: .seconds(Confetti.duration))
                isFinished = true
            }
        }
    }

    private func draw(_ piece: Confetti.Piece, at time: TimeInterval, in size: CGSize, on canvas: GraphicsContext) {
        guard let placement = Confetti.placement(of: piece, at: time) else {
            return
        }
        var layer = canvas
        layer.opacity = placement.opacity
        layer.translateBy(x: placement.x * size.width, y: placement.y * size.height)
        layer.rotate(by: .degrees(placement.turn * 360))
        let shape = CGRect(
            x: -Self.pieceSize.width / 2,
            y: -Self.pieceSize.height / 2,
            width: Self.pieceSize.width,
            height: Self.pieceSize.height
        )
        layer.fill(
            Path(roundedRect: shape, cornerRadius: 2),
            with: .color(Color(hue: piece.hue, saturation: 0.75, brightness: 1))
        )
    }
}
