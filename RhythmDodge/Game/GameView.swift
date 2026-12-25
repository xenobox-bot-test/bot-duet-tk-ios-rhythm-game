import SpriteKit
import SwiftUI

struct GameView: View {
    let session: GameSession
    @State private var scene: GameScene

    init(session: GameSession, onFinish: @escaping (Bool) -> Void) {
        self.session = session
        let scene = GameScene(session: session, size: CGSize(width: 390, height: 844))
        scene.onFinish = onFinish
        _scene = State(initialValue: scene)
    }

    var body: some View {
        ZStack {
            SpriteView(scene: scene, preferredFramesPerSecond: 120)
                .ignoresSafeArea()
            HUDView(board: session.board)
        }
    }
}
