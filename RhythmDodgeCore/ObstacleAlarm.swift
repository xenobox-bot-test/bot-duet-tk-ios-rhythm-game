import Foundation

struct ObstacleAlarm: Sendable {
    private var upcoming: [Note]

    init(chart: Chart) {
        upcoming = chart.notes.filter { $0.kind == .obstacle }
    }

    mutating func warns(at time: TimeInterval, in lane: Lane) -> Bool {
        while let first = upcoming.first, first.time - GameEngine.obstacleHalfWidth <= time {
            upcoming.removeFirst()
        }
        let index = upcoming
            .prefix { $0.time - GameEngine.obstacleHalfWidth - time <= Threat.warningTime }
            .firstIndex { $0.lane == lane }
        guard let index else {
            return false
        }
        upcoming.remove(at: index)
        return true
    }
}
