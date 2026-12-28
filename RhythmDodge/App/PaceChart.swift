import Charts
import SwiftUI

struct PaceChart: View {
    let comparison: PaceComparison

    var body: some View {
        VStack(spacing: 8) {
            Charts.Chart {
                ForEach(Array(comparison.best.enumerated()), id: \.offset) { index, score in
                    LineMark(
                        x: .value("진행", PaceComparison.percent(ofStep: index)),
                        y: .value("점수", score),
                        series: .value("판", "최고 기록")
                    )
                    .foregroundStyle(.white.opacity(0.45))
                    .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
                }
                ForEach(Array(comparison.current.enumerated()), id: \.offset) { index, score in
                    LineMark(
                        x: .value("진행", PaceComparison.percent(ofStep: index)),
                        y: .value("점수", score),
                        series: .value("판", "이번 판")
                    )
                    .foregroundStyle(Color.accentColor)
                    .lineStyle(StrokeStyle(lineWidth: 3))
                }
            }
            .chartXScale(domain: 0...100)
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 96)
            HStack(spacing: 16) {
                Label("이번 판", systemImage: "circle.fill")
                    .foregroundStyle(Color.accentColor)
                Label("전 최고 기록", systemImage: "circle.dashed")
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
            Text(comparison.text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement()
        .accessibilityLabel("최고 기록과 점수 비교")
        .accessibilityValue(comparison.text)
        .accessibilityIdentifier("pace-chart")
    }
}
