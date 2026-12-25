import SwiftUI

struct HUDView: View {
    let board: ScoreBoard

    var body: some View {
        VStack(spacing: 10) {
            HealthBar(health: board.health)
            HStack(alignment: .firstTextBaseline) {
                Text(board.score, format: .number)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .accessibilityIdentifier("score")
                Spacer()
                if board.multiplier > 1 {
                    Text("×\(board.multiplier)")
                        .font(.headline)
                        .foregroundStyle(Color.accentColor)
                }
            }
            if board.combo > 1 {
                VStack(spacing: 0) {
                    Text("\(board.combo)")
                        .font(.system(size: 48, weight: .black, design: .rounded))
                        .monospacedDigit()
                    Text("COMBO")
                        .font(.caption.bold())
                }
                .opacity(0.8)
                .padding(.top, 24)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .foregroundStyle(.white)
        .allowsHitTesting(false)
    }
}

private struct HealthBar: View {
    let health: Int

    private var fraction: Double {
        Double(health) / Double(ScoreBoard.maximumHealth)
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.15))
                Capsule()
                    .fill(fraction > 0.3 ? Color.accentColor : .red)
                    .frame(width: proxy.size.width * fraction)
            }
        }
        .frame(height: 8)
        .animation(.easeOut(duration: 0.15), value: health)
        .accessibilityElement()
        .accessibilityLabel("체력")
        .accessibilityValue("\(health)")
        .accessibilityIdentifier("health")
    }
}
