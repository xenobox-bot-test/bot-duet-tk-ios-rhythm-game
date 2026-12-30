import SwiftUI
import WidgetKit

struct DailyEntry: TimelineEntry {
    let glance: DailyGlance

    var date: Date {
        glance.date
    }
}

struct DailyProvider: TimelineProvider {
    func placeholder(in context: Context) -> DailyEntry {
        DailyEntry(glance: DailyGlance(date: .now))
    }

    func getSnapshot(in context: Context, completion: @escaping (DailyEntry) -> Void) {
        completion(DailyEntry(glance: DailyGlance(date: .now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyEntry>) -> Void) {
        let entries = WidgetDays.dates(from: .now).map { DailyEntry(glance: DailyGlance(date: $0)) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct DailyWidgetView: View {
    let glance: DailyGlance
    @Environment(\.widgetFamily) private var family

    private var tint: Color {
        Color(hue: glance.hue, saturation: 0.55, brightness: 1)
    }

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text("오늘의 도전 · \(glance.rule)")
            case .accessoryCircular:
                VStack(spacing: 2) {
                    Image(systemName: glance.icon)
                        .font(.title3)
                    Text(glance.difficulty)
                        .font(.caption2.bold())
                        .minimumScaleFactor(0.7)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("오늘의 도전, \(glance.rule), \(glance.difficulty)")
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Text("오늘의 도전")
                        .font(.headline)
                    Text(glance.rule)
                    Text("\(glance.difficulty) · \(glance.tempo)")
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                card
            }
        }
        .widgetURL(WidgetLink.daily.url)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color(hue: glance.hue, saturation: 0.7, brightness: 0.3), .black],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("오늘의 도전", systemImage: "calendar")
                .font(.caption.bold())
                .foregroundStyle(tint)
            Spacer(minLength: 0)
            Label(glance.rule, systemImage: glance.icon)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(glance.detail)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(2)
            Text("\(glance.difficulty) · \(glance.tempo)")
                .font(.caption.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

struct DailyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "daily", provider: DailyProvider()) { entry in
            DailyWidgetView(glance: entry.glance)
        }
        .configurationDisplayName("오늘의 도전")
        .description("그날의 규칙과 난이도를 보고, 누르면 바로 시작해요.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline
        ])
    }
}
