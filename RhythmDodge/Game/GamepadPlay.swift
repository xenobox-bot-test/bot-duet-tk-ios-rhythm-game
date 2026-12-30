import GameController

enum GamepadPlay: String, CaseIterable, Sendable {
    case dpadLeft
    case dpadDown
    case dpadRight
    case dpadUp
    case buttonX
    case buttonA
    case buttonB
    case buttonY
    case menu

    static let guideText = "게임패드를 연결하면 방향 버튼 ←·↓·→나 X·A·B로 치고, 메뉴 버튼으로 멈추고 다시 시작해요. 모아 둔 피버는 ↑나 Y로 써요."

    var action: KeyboardPlay.Action {
        switch self {
        case .dpadLeft, .buttonX: .lane(.left)
        case .dpadDown, .buttonA: .lane(.center)
        case .dpadRight, .buttonB: .lane(.right)
        case .dpadUp, .buttonY: .fever
        case .menu: .pause
        }
    }

    @MainActor
    private func input(in pad: GCExtendedGamepad) -> GCControllerButtonInput {
        switch self {
        case .dpadLeft: pad.dpad.left
        case .dpadDown: pad.dpad.down
        case .dpadRight: pad.dpad.right
        case .dpadUp: pad.dpad.up
        case .buttonX: pad.buttonX
        case .buttonA: pad.buttonA
        case .buttonB: pad.buttonB
        case .buttonY: pad.buttonY
        case .menu: pad.buttonMenu
        }
    }

    @MainActor
    static func connect(to scene: GameScene) {
        for pad in GCController.controllers().compactMap({ $0.extendedGamepad }) {
            for button in allCases {
                button.input(in: pad).pressedChangedHandler = { [weak scene] _, _, isDown in
                    MainActor.assumeIsolated {
                        scene?.press(button, isDown: isDown, at: ProcessInfo.processInfo.systemUptime)
                    }
                }
            }
        }
    }
}
