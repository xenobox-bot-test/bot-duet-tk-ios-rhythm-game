import SwiftUI

struct SettingsPresetView: View {
    @Binding var settings: GameSettings
    @State private var previous: GameSettings?
    @State private var mine = SettingsStore().mine

    private var usesMine: Bool {
        mine.map { settings.applying($0) == settings } ?? false
    }

    var body: some View {
        Form {
            Section {
                ForEach(SettingsPreset.allCases) { preset in
                    Button {
                        previous = previous ?? settings
                        settings = preset.applied(to: settings)
                    } label: {
                        row(
                            title: preset.title,
                            detail: preset.detail,
                            icon: preset.icon,
                            isCurrent: SettingsPreset.current(in: settings) == preset
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("preset-\(preset.rawValue)")
                }
            } footer: {
                Text("노트 속도와 크기, 화면에 보이는 것, 도와주는 소리만 바뀌어요. 음악 크기, 노트 색, 타이밍 보정은 그대로예요.")
            }
            Section {
                if let mine {
                    Button {
                        previous = previous ?? settings
                        settings = settings.applying(mine)
                    } label: {
                        row(title: "내 설정", detail: "저장해 둔 설정으로 한 번에 바꿔요.", icon: "person.fill", isCurrent: usesMine)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("my-settings")
                }
                Button(mine == nil ? "지금 설정을 내 설정으로 저장" : "지금 설정으로 바꿔 저장") {
                    SettingsStore().save(mine: settings)
                    mine = settings
                }
                .disabled(usesMine)
                .accessibilityIdentifier("save-my-settings")
            } footer: {
                Text("마음에 드는 설정을 저장해 두면, 다른 설정을 써 보다가 언제든 돌아올 수 있어요. 타이밍 보정, 알림, 한 주 목표, 칭호는 바뀌지 않아요.")
            }
            if let previous, previous != settings {
                Section {
                    Button("원래 설정으로 돌아가기") {
                        settings = previous
                        self.previous = nil
                    }
                    .accessibilityIdentifier("undo-preset")
                }
            }
        }
        .navigationTitle("한 번에 맞추기")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(title: String, detail: String, icon: String, isCurrent: Bool) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .foregroundStyle(Color.accentColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isCurrent {
                Image(systemName: "checkmark")
                    .foregroundStyle(Color.accentColor)
                    .accessibilityLabel("지금 설정")
            }
        }
        .padding(.vertical, 4)
        .contentShape(.rect)
    }
}
