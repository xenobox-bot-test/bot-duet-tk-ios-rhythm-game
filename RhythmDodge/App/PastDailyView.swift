import SwiftUI

struct PastDailyView: View {
    let days: [PastDaily]
    let months: [MonthlyRecord]
    let onSelect: (PastDaily) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let current = months.first {
                    Section("이번 달 메달") {
                        monthRow(for: current)
                    }
                }
                Section {
                    ForEach(days) { day in
                        Button {
                            onSelect(day)
                            dismiss()
                        } label: {
                            row(for: day)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("past-\(day.id)")
                    }
                } footer: {
                    Text("그날과 같은 노트와 규칙으로 해 볼 수 있어요. 연속 기록과 메달에는 들어가지 않아요.")
                }
                if months.count > 1 {
                    Section("지난 메달") {
                        ForEach(months.dropFirst()) { month in
                            HStack(spacing: 14) {
                                medalIcon(for: month)
                                Text(month.title)
                                Spacer()
                                Text(month.resultText)
                                    .foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
            .navigationTitle("지난 도전")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") {
                        dismiss()
                    }
                    .accessibilityIdentifier("past-close")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func monthRow(for month: MonthlyRecord) -> some View {
        HStack(spacing: 14) {
            medalIcon(for: month)
            VStack(alignment: .leading, spacing: 4) {
                Text(month.medal?.title ?? "아직 메달이 없어요")
                    .font(.headline)
                Text(month.progressText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("month-medal")
    }

    private func medalIcon(for month: MonthlyRecord) -> some View {
        Image(systemName: month.medal == nil ? "medal" : "medal.fill")
            .foregroundStyle(color(of: month.medal))
            .frame(width: 26)
            .accessibilityHidden(true)
    }

    private func color(of medal: MonthlyMedal?) -> Color {
        switch medal {
        case .gold: .yellow
        case .silver: Color(white: 0.8)
        case .bronze: Color(red: 0.8, green: 0.5, blue: 0.25)
        case nil: .secondary
        }
    }

    private func row(for day: PastDaily) -> some View {
        HStack(spacing: 14) {
            Image(systemName: day.isCleared ? "checkmark.seal.fill" : "circle.dashed")
                .foregroundStyle(day.isCleared ? Color.orange : .secondary)
                .frame(width: 26)
                .accessibilityLabel(day.isCleared ? "그날 성공" : "그날 못 깸")
            VStack(alignment: .leading, spacing: 4) {
                Text(day.title)
                    .font(.headline)
                Text(day.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "play.fill")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
