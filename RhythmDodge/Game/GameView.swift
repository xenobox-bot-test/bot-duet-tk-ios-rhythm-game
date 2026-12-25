import SpriteKit
import SwiftUI

struct GameView: View {
    let session: GameSession
    let onRestart: () -> Void
    let onQuit: () -> Void
    @State private var scene: GameScene
    @Environment(\.scenePhase) private var scenePhase

    init(
        session: GameSession,
        skin: PlayerSkin,
        onFinish: @escaping (Bool) -> Void,
        onRestart: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.session = session
        self.onRestart = onRestart
        self.onQuit = onQuit
        let scene = GameScene(session: session, size: CGSize(width: 390, height: 844), skin: skin)
        scene.onFinish = onFinish
        _scene = State(initialValue: scene)
    }

    var body: some View {
        ZStack {
            SpriteView(scene: scene, preferredFramesPerSecond: 120)
                .ignoresSafeArea()
            DangerOverlay(isVisible: session.board.isInDanger)
            HUDView(board: session.board, best: session.best, progress: session.progress, onPause: { session.pause() })
            if session.state.phase == .paused {
                PauseMenu(onResume: { session.resume() }, onRestart: onRestart, onQuit: onQuit)
            }
            if let countdown = session.countdown {
                Text("\(countdown)")
                    .font(.system(size: 120, weight: .black, design: .rounded))
                    .accessibilityIdentifier("countdown")
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                session.pause()
            }
        }
    }
}

private struct PauseMenu: View {
    let onResume: () -> Void
    let onRestart: () -> Void
    let onQuit: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 12) {
                Text("일시정지")
                    .font(.title.bold())
                    .padding(.bottom, 12)
                Button(action: onResume) {
                    Text("계속하기").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(.black)
                .accessibilityIdentifier("resume")
                Button(action: onRestart) {
                    Text("다시 시작").frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("restart")
                Button(action: onQuit) {
                    Text("그만하기").frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("quit")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .padding(40)
        }
    }
}
