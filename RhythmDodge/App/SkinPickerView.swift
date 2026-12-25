import SwiftUI

struct SkinPickerView: View {
    let flow: AppFlow
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 14) {
                    ForEach(PlayerSkin.allCases) { skin in
                        SkinTile(
                            skin: skin,
                            isUnlocked: skin.isUnlocked(by: flow.progress),
                            count: skin.count(in: flow.progress),
                            isSelected: skin == flow.skin
                        ) {
                            flow.choose(skin)
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("플레이어 모양")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") {
                        dismiss()
                    }
                    .accessibilityIdentifier("skins-done")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

private struct SkinTile: View {
    let skin: PlayerSkin
    let isUnlocked: Bool
    let count: Int
    let isSelected: Bool
    let onChoose: () -> Void

    var body: some View {
        Button(action: onChoose) {
            VStack(spacing: 10) {
                Path(skin.path)
                    .applying(CGAffineTransform(translationX: 30, y: 30).scaledBy(x: 1, y: -1))
                    .fill(isUnlocked ? Color.white : Color.gray.opacity(0.4))
                    .frame(width: 60, height: 60)
                Text(skin.title)
                    .font(.headline)
                Label(
                    isSelected ? "사용 중" : skin.requirement,
                    systemImage: isSelected ? "checkmark" : isUnlocked ? "lock.open" : "lock.fill"
                )
                .font(.caption)
                .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                if !isUnlocked {
                    ProgressView(value: Double(count), total: Double(skin.target)) {
                        EmptyView()
                    } currentValueLabel: {
                        Text("\(count)/\(skin.target)")
                            .font(.caption2)
                            .monospacedDigit()
                    }
                    .padding(.horizontal, 20)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(.white.opacity(isSelected ? 0.16 : 0.06), in: .rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
        .accessibilityIdentifier("skin-\(skin.rawValue)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
