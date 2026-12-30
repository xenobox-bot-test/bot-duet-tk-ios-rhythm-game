import Foundation

struct ChartDensity: Equatable, Sendable {
    static let parts = 24

    let levels: [Double]

    init(chart: Chart) {
        var weights = Array(repeating: 0.0, count: Self.parts)
        if chart.duration > 0 {
            for note in chart.notes {
                let part = Int(note.time / chart.duration * Double(Self.parts))
                weights[min(max(part, 0), Self.parts - 1)] += note.kind.isHittable ? 1 : Chart.wallWeight
            }
        }
        let highest = weights.max() ?? 0
        levels = highest > 0 ? weights.map { $0 / highest } : weights
    }

    var busiestPercent: Int? {
        guard let highest = levels.max(), highest > 0, let index = levels.firstIndex(of: highest) else {
            return nil
        }
        return Int(((Double(index) + 0.5) / Double(levels.count) * 100).rounded())
    }

    var text: String {
        busiestPercent.map { "가장 바쁜 곳은 곡의 \($0)%쯤이에요" } ?? "노트가 없어요"
    }
}
