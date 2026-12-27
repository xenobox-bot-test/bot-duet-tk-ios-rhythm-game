import SwiftUI

struct PlayCalendarView: View {
    let calendar: PlayCalendar

    var body: some View {
        Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            GridRow {
                ForEach(PlayCalendar.weekdays, id: \.self) { weekday in
                    Text(weekday)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            ForEach(Array(calendar.weeks.enumerated()), id: \.offset) { _, week in
                GridRow {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, day in
                        cell(for: day)
                    }
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(calendar.summary)
        .accessibilityIdentifier("play-calendar")
    }

    @ViewBuilder
    private func cell(for day: PlayCalendar.Day?) -> some View {
        if let day {
            Text("\(day.dayOfMonth)")
                .font(.caption2.bold())
                .monospacedDigit()
                .foregroundStyle(day.level > 1 ? Color.black : .white.opacity(day.level == 0 ? 0.45 : 0.95))
                .frame(maxWidth: .infinity, minHeight: 28)
                .background(color(for: day.level), in: .rect(cornerRadius: 6))
        } else {
            Color.clear
                .frame(maxWidth: .infinity, minHeight: 28)
        }
    }

    private func color(for level: Int) -> Color {
        switch level {
        case 0: .white.opacity(0.07)
        case 1: .accentColor.opacity(0.35)
        case 2: .accentColor.opacity(0.7)
        default: .accentColor
        }
    }
}
