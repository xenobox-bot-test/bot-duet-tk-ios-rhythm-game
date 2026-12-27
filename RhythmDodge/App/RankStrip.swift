import SwiftUI

struct RankStrip: View {
    let overview: RankOverview

    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(overview.ranks.enumerated()), id: \.offset) { _, rank in
                Text(rank?.rawValue ?? "–")
                    .font(.system(.caption2, design: .rounded, weight: .black))
                    .foregroundStyle(rank == .s ? Color.yellow : .white.opacity(rank == nil ? 0.35 : 0.9))
                    .frame(width: 16, height: 16)
                    .background(.white.opacity(0.1), in: .rect(cornerRadius: 4))
            }
        }
        .accessibilityElement()
        .accessibilityLabel(overview.spokenText)
    }
}
