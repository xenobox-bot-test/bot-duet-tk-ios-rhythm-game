import Foundation

struct PlayedInput: Codable, Equatable, Sendable {
    enum Action: String, Codable, Sendable {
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
    case best

    var title: String {
        switch self {
        case .demo: "시범"
        case .replay: "내 플레이"
        case .best: "최고 기록"
        }
    }

    var leaveTitle: String {
        switch self {
        case .demo: "내가 해 볼게요"
        case .replay: "결과로 돌아가기"
        case .best: "그만 보기"
        }
    }
}
