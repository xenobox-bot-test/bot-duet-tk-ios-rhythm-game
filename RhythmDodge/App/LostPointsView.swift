import SwiftUI

struct LostPointsView: View {
    let lost: LostPoints

    var body: some View {
        let losses = lost.losses
        if let first = losses.first {
            VStack(alignment: .leading, spacing: 8) {
                Text("놓친 점수")
                    .font(.subheadline.bold())
                ForEach(losses) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(item.cause.title)
                            Spacer()
                            Text("-\(item.points.formatted())")
                                .monospacedDigit()
                        }
                        ProgressView(value: lost.share(of: item.cause))
                            .tint(.orange)
                            .accessibilityHidden(true)
                    }
                    .font(.subheadline)
                    .accessibilityElement(children: .combine)
                }
                Text(first.cause.advice)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 320)
            .accessibilityIdentifier("lost-points")
        }
    }
}
