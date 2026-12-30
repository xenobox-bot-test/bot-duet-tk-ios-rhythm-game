import Foundation

struct GhostPath: Equatable, Sendable {
    private struct Step: Equatable, Sendable {
        let time: TimeInterval
        let lane: Lane
    }

    let isFriend: Bool
    private let steps: [Step]

    init(run: SavedRun, isMirrored: Bool, isFriend: Bool = false) {
        self.isFriend = isFriend
        steps = run.inputs.compactMap { input in
            guard input.action == .tap || input.action == .slide else {
                return nil
            }
            return Step(time: input.engineTime, lane: run.isMirrored == isMirrored ? input.lane : input.lane.mirrored)
        }
    }

    func lane(at time: TimeInterval) -> Lane {
        steps.last { $0.time <= time }?.lane ?? .center
    }
}
