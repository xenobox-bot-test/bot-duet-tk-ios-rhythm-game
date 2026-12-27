import SwiftUI

struct TopRunsView: View {
    let runs: [RankedRun]
    let place: Int?
    let showsTime: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(place.map { "내 순위 · 이번 판 \($0)위" } ?? "내 순위")
                .font(.headline)
                .accessibilityIdentifier("top-runs")
            ForEach(Array(runs.enumerated()), id: \.offset) { index, run in
                HStack(spacing: 12) {
                    Text("\(index + 1)")
                        .bold()
                        .frame(width: 18)
                    Text(showsTime ? Endless.timeText(run.score) : run.score.formatted())
                    Text(run.rank)
                        .bold()
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(index + 1 == place ? "이번 판" : run.date?.formatted(.dateTime.month().day()) ?? "")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(index + 1 == place ? Color.accentColor : Color.white)
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: 320)
        .padding(16)
        .background(Color.white.opacity(0.06), in: .rect(cornerRadius: 14))
    }
}
