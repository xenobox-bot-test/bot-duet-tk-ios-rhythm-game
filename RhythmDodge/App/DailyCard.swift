import SwiftUI

struct DailyStatus: Equatable {
    let challenge: DailyChallenge
    let best: Int
    let isCleared: Bool
    let streak: Int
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
        let base = "\(Int(status.challenge.song.beatsPerMinute)) BPM · \(status.challenge.difficulty.title)"
        return status.best > 0 ? "\(base) · 최고 \(status.best.formatted())" : base
    }
}
