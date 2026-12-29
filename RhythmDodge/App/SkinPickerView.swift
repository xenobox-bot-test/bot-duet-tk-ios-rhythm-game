import SwiftUI

struct SkinPickerView: View {
    @Bindable var flow: AppFlow
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                colors
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 14) {
                    ForEach(PlayerSkin.allCases) { skin in
                        SkinTile(
                            skin: skin,
                            tint: flow.tint,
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
            .navigationTitle("플레이어 꾸미기")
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

    private var colors: some View {
        let count = flow.achievements.count
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 2) {
                ForEach(PlayerTint.allCases) { tint in
                    TintButton(
                        tint: tint,
                        isUnlocked: tint.isUnlocked(by: count),
                        isSelected: tint == flow.tint
                    ) {
                        flow.choose(tint)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            Text(PlayerTint.hint(for: count))
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("tint-hint")
            Picker("플레이어 크기", selection: $flow.settings.playerSize) {
                ForEach(PlayerSize.allCases) { size in
                    Text(size.title).tag(size)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("player-size")
        }
    }
}

private struct TintButton: View {
    let tint: PlayerTint
    let isUnlocked: Bool
    let isSelected: Bool
    let onChoose: () -> Void

    var body: some View {
        Button(action: onChoose) {
            Circle()
                .fill(tint.fillStyle)
                .opacity(isUnlocked ? 1 : 0.25)
                .frame(width: 32, height: 32)
                .overlay {
                    if !isUnlocked {
                        Image(systemName: "lock.fill")
                            .font(.caption2)
                    }
                }
                .padding(4)
                .overlay {
                    Circle().stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 3)
                }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
        .accessibilityLabel("\(tint.title) 색")
        .accessibilityHint(isUnlocked ? "" : "업적 \(tint.target)개가 필요해요")
        .accessibilityIdentifier("tint-\(tint.rawValue)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct SkinTile: View {
    let skin: PlayerSkin
    let tint: PlayerTint
    let isUnlocked: Bool
    let count: Int
    let isSelected: Bool
    let onChoose: () -> Void

    var body: some View {
        Button(action: onChoose) {
            VStack(spacing: 10) {
                Path(skin.path)
                    .applying(CGAffineTransform(translationX: 30, y: 30).scaledBy(x: 1, y: -1))
                    .fill(isUnlocked ? tint.fillStyle : AnyShapeStyle(Color.gray.opacity(0.4)))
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
