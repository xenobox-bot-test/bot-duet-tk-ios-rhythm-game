import Charts
import SwiftUI

struct TimingChart: View {
    static let limit = JudgementWindow.standard.good * 1000

    let points: [TimingPoint]

    private var hits: [(time: Double, milliseconds: Double, judgement: Judgement)] {
        points.compactMap { point in
            point.offset.map { offset in
                (
                    time: point.time,
                    milliseconds: min(max(offset * 1000, -Self.limit), Self.limit),
                    judgement: point.judgement
                )
            }
        }
    }

    private var misses: [Double] {
        points.filter { $0.judgement == .miss }.map(\.time)
    }

    var body: some View {
        Charts.Chart {
            RuleMark(y: .value("기준", 0))
                .foregroundStyle(.white.opacity(0.4))
            ForEach(Array(misses.enumerated()), id: \.offset) { _, time in
                RuleMark(x: .value("시간", time))
                    .foregroundStyle(.red.opacity(0.35))
            }
            ForEach(Array(hits.enumerated()), id: \.offset) { _, hit in
                PointMark(x: .value("시간", hit.time), y: .value("오차", hit.milliseconds))
                    .foregroundStyle(hit.judgement == .perfect ? Color.accentColor : .yellow)
                    .symbolSize(18)
            }
        }
        .chartYScale(domain: -Self.limit...Self.limit)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading, values: [-Self.limit, 0, Self.limit]) { value in
                AxisValueLabel {
                    Text(value.index == 0 ? "빠름" : value.index == 1 ? "정확" : "느림")
                }
            }
        }
        .frame(height: 96)
        .accessibilityElement()
        .accessibilityLabel("타이밍 그래프")
        .accessibilityValue("맞힘 \(hits.count), 놓침 \(misses.count)")
        .accessibilityIdentifier("timing-chart")
    }
}
