import Foundation

struct ChartMap: Equatable, Sendable {
    struct Part: Equatable, Identifiable, Sendable {
        let id: Int
        let start: TimeInterval
        let length: TimeInterval
        let notes: [Note]
        let hits: Int
        let obstacles: Int

        var title: String {
            Endless.timeText(Int(start))
        }

        var summary: String {
            "\(title)부터 노트 \(hits)개, 장애물 \(obstacles)개"
        }

        func offset(of time: TimeInterval) -> Double {
            (time - start) / length
        }
    }

    static let partLength: TimeInterval = 10
    static let reach: TimeInterval = 0.5

    let parts: [Part]

    init(chart: Chart) {
        let last = chart.notes.map(\.endTime).max() ?? 0
        let count = chart.notes.isEmpty ? 0 : Int(last / Self.partLength) + 1
        parts = (0..<count).map { index in
            let start = Double(index) * Self.partLength
            let end = start + Self.partLength
            let own = chart.notes.filter { $0.time >= start && $0.time < end }
            return Part(
                id: index,
                start: start,
                length: Self.partLength,
                notes: chart.notes.filter { $0.endTime >= start - Self.reach && $0.time < end + Self.reach },
                hits: own.filter(\.kind.isHittable).count,
                obstacles: own.filter { !$0.kind.isHittable }.count
            )
        }
    }
}
