import Foundation

struct PlayedInput: Equatable, Sendable {
    enum Action: Equatable, Sendable {
        case tap
        case release
        case slide
        case fever
    }

    let action: Action
    let lane: Lane
    let inputTime: TimeInterval
    let engineTime: TimeInterval
}

enum Watching: Equatable, Sendable {
    case demo
    case replay

    var title: String {
        switch self {
        case .demo: "시범"
        case .replay: "내 플레이"
        }
    }

    var leaveTitle: String {
        switch self {
        case .demo: "내가 해 볼게요"
        case .replay: "결과로 돌아가기"
        }
    }
}
