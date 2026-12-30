import Foundation

enum SongMoment: Equatable, Sendable {
    case halfway
    case finalStretch

    static let shortestSong: TimeInterval = 30
    static let finalSeconds: TimeInterval = 10

    var text: String {
        switch self {
        case .halfway: "절반 왔어요!"
        case .finalStretch: "마지막 10초!"
        }
    }

    static func passed(from old: TimeInterval, to new: TimeInterval, duration: TimeInterval) -> SongMoment? {
        guard duration >= shortestSong else {
            return nil
        }
        let moments: [(SongMoment, TimeInterval)] = [(.finalStretch, duration - finalSeconds), (.halfway, duration / 2)]
        return moments.first { old < $0.1 && $0.1 <= new }?.0
    }
}
