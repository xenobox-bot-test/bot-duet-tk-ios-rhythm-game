import SwiftUI

struct MissionCard: View {
    let missions: [MissionStatus]
    let weeklyGoal: String?
    let streak: String?
    let today: DaySummary?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("오늘의 미션")
                    .font(.headline)
                Spacer()
                Text("하나에 경험치 \(PlayerLevel.missionReward) · 모두 끝내면 +\(PlayerLevel.missionBonus)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(missions) { status in
                HStack(spacing: 12) {
                    Image(systemName: status.isDone ? "checkmark.circle.fill" : status.mission.kind.icon)
                        .foregroundStyle(status.isDone ? Color.green : Color.secondary)
                        .frame(width: 22)
                        .accessibilityHidden(true)
                    Text(status.mission.title)
                        .font(.subheadline)
                        .foregroundStyle(status.isDone ? Color.secondary : Color.primary)
                    Spacer()
                    ProgressView(value: Double(status.count), total: Double(status.mission.target))
                        .tint(status.isDone ? Color.green : Color.accentColor)
                        .frame(width: 64)
                        .accessibilityHidden(true)
                    Text("\(status.count)/\(status.mission.target)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 52, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("mission-\(status.mission.kind.rawValue)")
            }
            if let weeklyGoal {
                Divider()
                Label(weeklyGoal, systemImage: "calendar")
                    .font(.subheadline)
                    .accessibilityIdentifier("weekly-goal")
            }
            if let streak {
                Divider()
                Label(streak, systemImage: "flame.fill")
                    .font(.subheadline)
                    .accessibilityIdentifier("play-streak")
            }
            if let today {
                Divider()
                HStack {
                    Label(today.text, systemImage: "sun.max.fill")
                    Spacer()
                    if let change = today.changeText {
                        Text(change)
                            .foregroundStyle(today.isBetter ? Color.green : Color.secondary)
                    }
                }
                .font(.subheadline)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("today-summary")
                if let best = today.bestText {
                    Label(best, systemImage: "hand.thumbsup.fill")
                        .font(.subheadline)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .accessibilityIdentifier("today-best")
                }
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.06), in: .rect(cornerRadius: 14))
    }
}
