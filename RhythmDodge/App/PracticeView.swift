import SwiftUI

struct PracticeView: View {
    let practice: Practice
    @Binding var settings: GameSettings
    let skin: PlayerSkin
    let tint: PlayerTint
    let onStart: () -> Void
    let onReturn: () -> Void
    let onQuit: () -> Void

    var body: some View {
        ZStack {
            if practice.status == .completed {
                completed
            } else {
                GameView(
                    session: practice.session,
                    settings: $settings,
                    skin: skin,
                    tint: tint,
                    onFinish: { _ in practice.finishStage() },
                    onRestart: { practice.restartStage() },
                    onQuit: onQuit
                )
                .id(ObjectIdentifier(practice.session))
                guide
            }
        }
    }

    private var guide: some View {
        VStack(spacing: 8) {
            Text(practice.title)
                .font(.caption.bold())
                .foregroundStyle(Color.accentColor)
                .accessibilityIdentifier("practice-stage")
            Text(practice.text)
                .font(.headline)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("practice-guide")
            if practice.status == .retrying {
                Text("괜찮아요, 한 번 더 해 볼게요")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(.black.opacity(0.6), in: .rect(cornerRadius: 16))
        .padding(.horizontal, 20)
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, 170)
        .opacity(practice.session.state.phase == .paused ? 0 : 1)
        .allowsHitTesting(false)
    }

    private var completed: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 72))
                .foregroundStyle(Color.accentColor)
            Text(practice.guide == nil ? "준비 끝!" : "잘했어요!")
                .font(.largeTitle.bold())
                .accessibilityIdentifier("practice-done")
            Text(practice.guide.map { "\($0.title) 연습을 마쳤어요" } ?? "이제 진짜 곡에 도전해 보세요")
                .foregroundStyle(.secondary)
            Spacer()
            if let song = practice.returnsTo {
                Button(action: onReturn) {
                    Text("\(song.title) 다시 도전")
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(.black)
                .accessibilityIdentifier("practice-return")
                againButton
                    .buttonStyle(.bordered)
            } else {
                againButton
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(.black)
            }
            Button(action: onQuit) {
                Text("곡 선택").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .controlSize(.large)
        .padding(24)
    }

    private var againButton: some View {
        Button {
            if practice.guide == nil {
                onStart()
            } else {
                practice.restartStage()
            }
        } label: {
            Text(practice.guide == nil ? "첫 곡 시작" : "한 번 더").frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("practice-start")
    }
}
