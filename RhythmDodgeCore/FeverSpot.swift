import Foundation

enum FeverSpot {
    static func bestStart(in chart: Chart, from startTime: TimeInterval = 0) -> TimeInterval? {
        let times = chart.notes
            .filter { $0.kind.isHittable && $0.time >= startTime }
            .map(\.time)
            .sorted()
        let needed = ScoreBoard.feverTarget / 2
        guard times.count > needed else {
            return nil
        }
        var best: (start: TimeInterval, count: Int)?
        var end = needed
        for index in needed..<times.count {
            while end < times.count, times[end] < times[index] + ScoreBoard.feverDuration {
                end += 1
            }
            let count = end - index
            if count > (best?.count ?? 0) {
                best = (start: times[index], count: count)
            }
        }
        return best?.start
    }
}
