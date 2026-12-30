import SwiftUI
import WidgetKit

struct WeeklyEntry: TimelineEntry {
    let glance: WeeklyGlance

    var date: Date {
        glance.date
    }
}

struct WeeklyProvider: TimelineProvider {
    func placeholder(in context: Context) -> WeeklyEntry {
        WeeklyEntry(glance: WeeklyGlance(date: .now))
    }

    func getSnapshot(in context: Context, completion: @escaping (WeeklyEntry) -> Void) {
        completion(WeeklyEntry(glance: WeeklyGlance(date: .now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WeeklyEntry>) -> Void) {
        let entries = WidgetDays.dates(from: .now).map { WeeklyEntry(glance: WeeklyGlance(date: $0)) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct WeeklyWidgetView: View {
    let glance: WeeklyGlance

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("이번 주의 코스", systemImage: "flag.checkered")
                .font(.caption.bold())
                .foregroundStyle(.cyan)
            Spacer(minLength: 0)
            ForEach(glance.songs, id: \.self) { title in
                Text(title)
                    .font(.subheadline.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
            Text("\(glance.deadline) · \(glance.length)")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(WidgetLink.weekly.url)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(hue: 0.55, saturation: 0.7, brightness: 0.3), .black], startPoint: .top, endPoint: .bottom)
        }
    }
}

struct WeeklyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "weekly", provider: WeeklyProvider()) { entry in
            WeeklyWidgetView(glance: entry.glance)
        }
        .configurationDisplayName("이번 주의 코스")
        .description("이번 주에 이어서 할 세 곡과 남은 날을 보고, 누르면 바로 시작해요.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
