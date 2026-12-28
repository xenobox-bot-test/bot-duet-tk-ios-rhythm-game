import SwiftUI

struct PastDailyView: View {
    let days: [PastDaily]
    let onSelect: (PastDaily) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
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
                    Text("그날과 같은 노트와 규칙으로 해 볼 수 있어요. 연속 기록에는 들어가지 않아요.")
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
