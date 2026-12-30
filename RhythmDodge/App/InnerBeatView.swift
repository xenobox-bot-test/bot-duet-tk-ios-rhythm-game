import SwiftUI

struct InnerBeatView: View {
    let test: InnerBeatTest
    @Binding var settings: GameSettings
    let skin: PlayerSkin
    let tint: PlayerTint
    let best: Int?
    let onQuit: () -> Void

    var body: some View {
        switch test.outcome {
        case .measuring:
            ZStack {
                GameView(
                    session: test.session,
                    settings: $settings,
                    skin: skin,
                    tint: tint,
                    onFinish: { _ in test.finish() },
                    onRestart: { test.restart() },
                    onQuit: onQuit
                )
                .id(ObjectIdentifier(test.session))
                guide
            }
        case .tooFewTaps:
            result(
                icon: "hand.tap.fill",
                title: "박자를 재지 못했어요",
                detail: "음악이 꺼진 뒤에도 박자마다 한 번씩 계속 탭해 주세요",
                isBest: false
            )
        case .measured(let score, let isBest):
            result(
                icon: "metronome.fill",
                title: "평균 \(score.average)ms 차이",
                detail: "\(score.text)\n\(score.driftText)",
                isBest: isBest
            )
        }
    }

    private var guide: some View {
        Text(test.session.isSilent ? "이제 음악 없이, 같은 빠르기로 계속!" : "음악에 맞춰 가운데 레인을 탭하세요. 곧 음악이 꺼져요")
            .font(.headline)
            .multilineTextAlignment(.center)
            .accessibilityIdentifier("inner-beat-guide")
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(.black.opacity(0.6), in: .rect(cornerRadius: 16))
            .padding(.horizontal, 20)
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(.top, 170)
            .opacity(test.session.state.phase == .paused ? 0 : 1)
            .allowsHitTesting(false)
    }

    private func result(icon: String, title: String, detail: String, isBest: Bool) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 64))
                .foregroundStyle(Color.accentColor)
            Text(title)
                .font(.title.bold())
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("inner-beat-result")
            Text(detail)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            if isBest {
                Label("신기록!", systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(.yellow)
                    .accessibilityIdentifier("inner-beat-best")
            } else if let best {
                Text("최고 기록 \(best)ms")
                    .font(.subheadline.bold())
                    .monospacedDigit()
            }
            Spacer()
            Button {
                test.restart()
            } label: {
                Text("다시 해 보기").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(.black)
            .accessibilityIdentifier("inner-beat-retry")
            Button(action: onQuit) {
                Text("곡 선택").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("inner-beat-quit")
        }
        .controlSize(.large)
        .padding(24)
    }
}
