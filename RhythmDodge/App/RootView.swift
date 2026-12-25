import SwiftUI

struct RootView: View {
    @State private var flow = AppFlow(makeFeedback: { LiveFeedback(song: $0, settings: $1) })

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch flow.screen {
            case .select:
                SongSelectView(flow: flow)
            case .playing(let session):
                GameView(
                    session: session,
                    onFinish: { flow.finish(cleared: $0) },
                    onRestart: { flow.restart() },
                    onQuit: { flow.showSelection() }
                )
                    .id(ObjectIdentifier(session))
            case .practice(let practice):
                PracticeView(
                    practice: practice,
                    onStart: { flow.startFirstSong() },
                    onQuit: { flow.showSelection() }
                )
            case .result(let result):
                ResultView(
                    result: result,
                    settings: $flow.settings,
                    onRetry: { flow.restart() },
                    onSelectSong: { flow.showSelection() }
                )
            }
        }
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
        .onAppear {
            if LaunchOptions.showsPractice {
                flow.startPractice(autoPlays: true)
            } else if LaunchOptions.autoPlays {
                flow.song = LaunchOptions.demoSong
                flow.start(autoPlays: true)
            }
        }
    }
}

#Preview {
    RootView()
}
