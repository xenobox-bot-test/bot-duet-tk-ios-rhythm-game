import SwiftUI

struct SettingsPresetView: View {
    @Binding var settings: GameSettings
    @State private var previous: GameSettings?

    var body: some View {
        Form {
            Section {
                ForEach(SettingsPreset.allCases) { preset in
                    Button {
                        previous = previous ?? settings
                        settings = preset.applied(to: settings)
                    } label: {
                        row(for: preset)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("preset-\(preset.rawValue)")
                }
            } footer: {
                Text("노트 속도와 크기, 화면에 보이는 것, 도와주는 소리만 바뀌어요. 음악 크기, 노트 색, 타이밍 보정은 그대로예요.")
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

    private func row(for preset: SettingsPreset) -> some View {
        HStack(spacing: 14) {
            Image(systemName: preset.icon)
                .foregroundStyle(Color.accentColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(preset.title)
                    .font(.headline)
                Text(preset.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if SettingsPreset.current(in: settings) == preset {
                Image(systemName: "checkmark")
                    .foregroundStyle(Color.accentColor)
                    .accessibilityLabel("지금 설정")
            }
        }
        .padding(.vertical, 4)
        .contentShape(.rect)
    }
}
