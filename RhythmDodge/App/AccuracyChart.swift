import Charts
import SwiftUI

struct AccuracyChart: View {
    let accuracies: [Double]

    private var average: Double {
        accuracies.isEmpty ? 0 : accuracies.reduce(0, +) / Double(accuracies.count)
    }

    var body: some View {
        Charts.Chart {
            RuleMark(y: .value("평균", average))
                .foregroundStyle(.white.opacity(0.35))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            ForEach(Array(accuracies.enumerated()), id: \.offset) { index, accuracy in
                LineMark(x: .value("판", index + 1), y: .value("정확도", accuracy))
                    .foregroundStyle(Color.accentColor)
                PointMark(x: .value("판", index + 1), y: .value("정확도", accuracy))
                    .foregroundStyle(Color.accentColor)
                    .symbolSize(24)
            }
        }
        .chartXScale(domain: 1...max(accuracies.count, 2))
        .chartYScale(domain: 0...1)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 0.5, 1]) { value in
                AxisGridLine()
                AxisValueLabel {
                    Text((value.as(Double.self) ?? 0).formatted(.percent.precision(.fractionLength(0))))
                }
            }
        }
        .frame(height: 120)
        .accessibilityElement()
        .accessibilityLabel("최근 정확도 그래프")
        .accessibilityValue("평균 \(average.formatted(.percent.precision(.fractionLength(1))))")
        .accessibilityIdentifier("accuracy-chart")
    }
}
