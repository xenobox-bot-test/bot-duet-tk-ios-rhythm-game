import SwiftUI

struct CalibrationView: View {
    let calibration: Calibration
    @Binding var settings: GameSettings
    let skin: PlayerSkin
    let tint: PlayerTint
    let onApply: () -> Void
    let onQuit: () -> Void

    var body: some View {
        switch calibration.outcome {
        case .measuring:
            ZStack {
                GameView(
                    session: calibration.session,
                    settings: $settings,
                    skin: skin,
                    tint: tint,
                    onFinish: { _ in calibration.finish() },
                    onRestart: { calibration.restart() },
                    onQuit: onQuit
                )
                .id(ObjectIdentifier(calibration.session))
                guide
            }
        case .tooFewTaps:
            result(
                icon: "hand.tap.fill",
                title: "탭이 모자라요",
                message: "가운데 레인을 \(Calibration.requiredTaps)번 이상 탭해 주세요"
            )
        case .measured(let milliseconds):
            result(
                icon: "metronome.fill",
                title: title(for: milliseconds),
                message: "지금 보정은 \(settings.inputOffsetMilliseconds)ms예요"
            )
        }
    }

    private var guide: some View {
        Text("소리를 들으면서 가운데 레인을 박자에 맞춰 탭하세요")
            .font(.headline)
            .multilineTextAlignment(.center)
            .accessibilityIdentifier("calibration-guide")
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(.black.opacity(0.6), in: .rect(cornerRadius: 16))
            .padding(.horizontal, 20)
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(.top, 170)
            .opacity(calibration.session.state.phase == .paused ? 0 : 1)
            .allowsHitTesting(false)
    }

    private func title(for milliseconds: Int) -> String {
        switch milliseconds {
        case 0: "딱 맞게 누르고 있어요"
        case ..<0: "\(-milliseconds)ms 빠르게 눌렀어요"
        default: "\(milliseconds)ms 느리게 눌렀어요"
        }
    }

    private func result(icon: String, title: String, message: String) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 64))
                .foregroundStyle(Color.accentColor)
            Text(title)
                .font(.title.bold())
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("calibration-result")
            Text(message)
                .foregroundStyle(.secondary)
            Spacer()
            if case .measured(let milliseconds) = calibration.outcome {
                Button(action: onApply) {
                    Text("보정을 \(milliseconds)ms로 맞추기").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(.black)
                .accessibilityIdentifier("calibration-apply")
            }
            Button {
                calibration.restart()
            } label: {
                Text("다시 재기").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("calibration-retry")
            Button(action: onQuit) {
                Text("그만두기").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .controlSize(.large)
        .padding(24)
    }
}
