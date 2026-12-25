import SwiftUI

struct RootView: View {
    @State private var session: GameSession?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let session {
                GameView(session: session) { _ in
                    self.session = nil
                }
                .id(ObjectIdentifier(session))
            } else {
                title
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if LaunchOptions.autoPlays {
                start()
            }
        }
    }

    private var title: some View {
        VStack(spacing: 12) {
            Text("Rhythm Dodge")
                .font(.largeTitle.bold())
            Text("박자에 맞춰 치고, 장애물은 피하세요")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("시작", action: start)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.top, 24)
        }
        .foregroundStyle(.white)
    }

    private func start() {
        let chart = Chart(song: Song.library[0], difficulty: .normal)
        session = GameSession(chart: chart, autoPlays: LaunchOptions.autoPlays)
    }
}

#Preview {
    RootView()
}
