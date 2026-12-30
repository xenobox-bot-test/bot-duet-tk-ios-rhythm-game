import GameController

enum KeyboardPlay {
    enum Action: Equatable, Sendable {
        case lane(Lane)
        case pause
        case fever
    }

    static let guideText = "블루투스 키보드를 연결하면 A·S·D, J·K·L이나 화살표 ←·↓·→로 치고, 스페이스로 멈추고 다시 시작해요. 피버를 모아 두었으면 F나 ↑로 써요."

    static func action(for code: GCKeyCode) -> Action? {
        if code == .keyA || code == .keyJ || code == .leftArrow {
            return .lane(.left)
        }
        if code == .keyS || code == .keyK || code == .downArrow {
            return .lane(.center)
        }
        if code == .keyD || code == .keyL || code == .rightArrow {
            return .lane(.right)
        }
        if code == .keyF || code == .upArrow {
            return .fever
        }
        return code == .spacebar ? .pause : nil
    }

    @MainActor
    static func connect(to scene: GameScene) {
        GCKeyboard.coalesced?.keyboardInput?.keyChangedHandler = { [weak scene] _, _, code, isDown in
            MainActor.assumeIsolated {
                scene?.key(code, isDown: isDown, at: ProcessInfo.processInfo.systemUptime)
            }
        }
    }
}
