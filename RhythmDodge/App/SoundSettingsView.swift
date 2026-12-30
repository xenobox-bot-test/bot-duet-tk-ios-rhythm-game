import SwiftUI

struct SoundSettingsView: View {
    @Binding var settings: GameSettings

    private var music: Binding<Double> {
        Binding(get: { Double(settings.musicPercent) }, set: { settings.setMusic(percent: Int($0)) })
    }

    private var effects: Binding<Double> {
        Binding(get: { Double(settings.effectsPercent) }, set: { settings.setEffects(percent: Int($0)) })
    }

    var body: some View {
        Form {
            Section {
                Picker("치는 소리", selection: $settings.hitSound) {
                    ForEach(HitSound.allCases) { sound in
                        Text(sound.title).tag(sound)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(!settings.playsEffects)
                .accessibilityIdentifier("hit-sound")
            } header: {
                Text("치는 소리")
            } footer: {
                Text("고르면 한 번 들려줘요. 멜로디는 레인마다 곡에 맞는 다른 음이 나요. 다음 판부터 바뀌어요.")
            }
            Section {
                volumeRow("음악", percent: settings.musicPercent, value: music, isOn: settings.playsMusic)
                volumeRow("효과음", percent: settings.effectsPercent, value: effects, isOn: settings.playsEffects)
            } header: {
                Text("소리 크기")
            } footer: {
                Text("음악이 치는 소리를 가리면 음악을 조금 줄여 보세요.")
            }
            Section {
                Picker("멜로디 악기", selection: $settings.melody) {
                    Text("곡마다 다르게").tag(Instrument?.none)
                    ForEach(Instrument.allCases) { instrument in
                        Text(instrument.title).tag(Instrument?.some(instrument))
                    }
                }
                .disabled(!settings.playsMusic)
                .accessibilityIdentifier("melody")
            } footer: {
                Text("모든 곡의 멜로디를 고른 악기로 바꿔요. 고르면 지금 고른 곡으로 들려줘요.")
            }
            Section {
                Toggle("박자마다 진동", isOn: $settings.vibratesOnBeats)
                    .disabled(!settings.usesHaptics)
                    .accessibilityIdentifier("beat-haptics")
                Toggle("박자마다 똑딱 소리", isOn: $settings.ticksOnBeats)
                    .disabled(!settings.playsEffects)
                    .accessibilityIdentifier("beat-ticks")
            } footer: {
                Text("소리를 끄고 할 때는 손으로 박자를 느낄 수 있고, 박자를 놓칠 때는 똑딱 소리를 따라 칠 수 있어요. 진동이나 효과음이 켜져 있어야 해요.")
            }
            Section {
                Toggle("장애물을 소리로 알리기", isOn: $settings.warnsBySound)
                    .disabled(!settings.playsEffects)
                    .accessibilityIdentifier("sound-warning")
            } footer: {
                Text("지금 있는 레인으로 장애물이 오면 부딪히기 조금 전에 짧은 소리가 나요. 효과음이 켜져 있어야 해요.")
            }
            Section {
                Toggle("레인 쪽에서 들리는 소리", isOn: $settings.pansByLane)
                    .disabled(!settings.playsEffects)
                    .accessibilityIdentifier("lane-pan")
            } footer: {
                Text("왼쪽 레인의 소리는 왼쪽에서, 오른쪽 레인의 소리는 오른쪽에서 들려요. 양쪽 이어폰을 끼면 잘 느껴져요.")
            }
        }
        .navigationTitle("소리와 박자")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func volumeRow(_ title: String, percent: Int, value: Binding<Double>, isOn: Bool) -> some View {
        HStack(spacing: 14) {
            Text(title)
                .frame(width: 56, alignment: .leading)
            Slider(
                value: value,
                in: Double(GameSettings.volumeRange.lowerBound)...Double(GameSettings.volumeRange.upperBound),
                step: Double(GameSettings.volumeStep)
            )
            .accessibilityLabel("\(title) 크기")
            Text("\(percent)%")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 48, alignment: .trailing)
                .accessibilityHidden(true)
        }
        .disabled(!isOn)
    }
}
