import SwiftUI
import WidgetKit

struct PickEntry: TimelineEntry {
    let glance: PickGlance

    var date: Date {
        glance.date
    }
}

struct PickProvider: TimelineProvider {
    func placeholder(in context: Context) -> PickEntry {
        PickEntry(glance: PickGlance(date: .now))
    }

    func getSnapshot(in context: Context, completion: @escaping (PickEntry) -> Void) {
        completion(PickEntry(glance: PickGlance(date: .now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PickEntry>) -> Void) {
        let entries = WidgetDays.dates(from: .now).map { PickEntry(glance: PickGlance(date: $0)) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct PickWidgetView: View {
    let glance: PickGlance

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("오늘의 추천 곡", systemImage: "star.fill")
                .font(.caption.bold())
                .foregroundStyle(.yellow)
            Spacer(minLength: 0)
            Text(glance.title)
                .font(.title3.bold())
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            Text(glance.tempo)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
            Spacer(minLength: 0)
            Text(glance.reward)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(WidgetLink.pick.url)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(hue: glance.hue, saturation: 0.7, brightness: 0.35), .black], startPoint: .top, endPoint: .bottom)
        }
    }
}

struct PickWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "pick", provider: PickProvider()) { entry in
            PickWidgetView(glance: entry.glance)
        }
        .configurationDisplayName("오늘의 추천 곡")
        .description("날마다 바뀌는 추천 곡을 보고, 누르면 바로 시작해요.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
