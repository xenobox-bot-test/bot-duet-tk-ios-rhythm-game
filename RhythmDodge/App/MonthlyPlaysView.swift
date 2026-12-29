import Charts
import SwiftUI

struct MonthlyPlaysView: View {
    let monthly: MonthlyPlays

    var body: some View {
        Charts.Chart(monthly.months) { month in
            BarMark(x: .value("달", month.title), y: .value("판", month.plays))
                .foregroundStyle(Color.accentColor.opacity(month == monthly.months.last ? 1 : 0.5))
                .cornerRadius(4)
                .annotation(position: .top) {
                    if month.plays > 0 {
                        Text(month.plays, format: .number)
                            .font(.caption2)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
        }
        .chartYAxis(.hidden)
        .frame(height: 130)
        .accessibilityElement()
        .accessibilityLabel("달마다 플레이한 판")
        .accessibilityValue(monthly.months.map { "\($0.title) \($0.plays)판" }.joined(separator: ", "))
        .accessibilityIdentifier("monthly-plays")
    }
}
