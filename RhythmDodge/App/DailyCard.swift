import SwiftUI

struct DailyStatus: Equatable {
    let challenge: DailyChallenge
    let best: Int
    let isCleared: Bool
    let streak: Int
    let week: [Bool]
}

struct DailyCard: View {
    let status: DailyStatus
    let date: Date
    let onStart: () -> Void

    var body: some View {
        Button(action: onStart) {
            HStack(spacing: 14) {
                Image(systemName: status.isCleared ? "checkmark.seal.fill" : "calendar")
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 4) {
                    Text("오늘의 도전 · \(date.formatted(.dateTime.month().day()))")
                        .font(.headline)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 5) {
                        ForEach(Array(status.week.enumerated()), id: \.offset) { _, isCleared in
                            Circle()
                                .fill(isCleared ? Color.orange : Color.white.opacity(0.18))
                                .frame(width: 7, height: 7)
                        }
                    }
                    .accessibilityElement()
                    .accessibilityLabel("최근 7일 가운데 \(status.week.filter { $0 }.count)일 성공")
                }
                Spacer()
                if status.streak > 0 {
                    Label("\(status.streak)일", systemImage: "flame.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(.orange)
                        .accessibilityLabel("연속 \(status.streak)일")
                }
                Image(systemName: "play.fill")
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .background(Color.accentColor.opacity(0.16), in: .rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("daily")
    }

    private var detail: String {
        if status.isCleared, let wait = DailyChallenge.waitText(from: date) {
            return "성공! 다음 도전까지 \(wait)"
        }
        let base = [
            "\(Int(status.challenge.song.beatsPerMinute)) BPM",
            status.challenge.difficulty.title,
            status.challenge.rule.title
        ].compactMap { $0 }.joined(separator: " · ")
        return status.best > 0 ? "\(base) · 최고 \(status.best.formatted())" : base
    }
}
