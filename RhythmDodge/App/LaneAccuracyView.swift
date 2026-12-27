import SwiftUI

struct LaneAccuracyView: View {
    let board: ScoreBoard

    var body: some View {
        HStack(spacing: 14) {
            ForEach(Lane.allCases, id: \.self) { lane in
                let accuracy = board.accuracy(in: lane)
                VStack(spacing: 6) {
                    Text(lane.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ProgressView(value: accuracy ?? 0)
                        .tint(color(for: accuracy))
                        .accessibilityHidden(true)
                    Text(accuracy?.formatted(.percent.precision(.fractionLength(0))) ?? "–")
                        .font(.subheadline.bold())
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: 320)
        .accessibilityIdentifier("lane-accuracy")
    }

    private func color(for accuracy: Double?) -> Color {
        switch accuracy ?? 0 {
        case 0.9...: .accentColor
        case 0.7...: .yellow
        default: .red
        }
    }
}
