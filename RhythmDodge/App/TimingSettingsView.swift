import SwiftUI

struct TimingSettingsView: View {
    @Binding var settings: GameSettings
    let onCalibrate: () -> Void

    private var offset: Binding<Double> {
        Binding(
            get: { Double(settings.inputOffsetMilliseconds) },
            set: { settings.setInputOffset(milliseconds: Int($0)) }
        )
    }

    var body: some View {
        Form {
            Section {
                LabeledContent("보정") {
                    Text("\(settings.inputOffsetMilliseconds)ms")
                        .monospacedDigit()
                        .accessibilityIdentifier("offset-value")
                }
                Slider(
                    value: offset,
                    in: Double(GameSettings.offsetRange.lowerBound)...Double(GameSettings.offsetRange.upperBound),
                    step: Double(GameSettings.offsetStep)
                )
                .accessibilityLabel("타이밍 보정")
                .accessibilityIdentifier("offset")
                Button("박자에 맞춰 탭해서 재기", action: onCalibrate)
                .accessibilityIdentifier("calibrate")
                Button("0으로 되돌리기") {
                    settings.setInputOffset(milliseconds: 0)
                }
                .disabled(settings.inputOffsetMilliseconds == 0)
            } header: {
                Text("타이밍 보정 · \(settings.audioOutput.title)")
            } footer: {
                Text("느림이 자주 나오면 값을 올리고, 빠름이 자주 나오면 내리세요. 무선 이어폰은 소리가 늦게 나와서 값을 따로 기억해요. 연결하면 알아서 바뀌고, 처음 연결했을 때 한 번 재 두면 좋아요.")
            }
        }
        .navigationTitle("타이밍 보정")
        .navigationBarTitleDisplayMode(.inline)
    }
}
