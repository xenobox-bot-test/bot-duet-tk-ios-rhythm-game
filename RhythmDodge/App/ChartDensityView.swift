import SwiftUI

struct ChartDensityView: View {
    private let density: ChartDensity
    private let farthestPercent: Int?

    init(song: Song, difficulty: Difficulty, farthestPercent: Int?) {
        density = ChartDensity(chart: Chart(song: song, difficulty: difficulty))
        self.farthestPercent = farthestPercent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(Array(density.levels.enumerated()), id: \.offset) { index, level in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.accentColor.opacity(isReached(index) ? 0.35 + 0.65 * level : 0.2))
                        .frame(height: 4 + 26 * level)
                }
            }
            .frame(height: 30, alignment: .bottom)
            .accessibilityHidden(true)
            Text(density.text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func isReached(_ index: Int) -> Bool {
        guard let farthestPercent else {
            return true
        }
        return index * 100 < farthestPercent * density.levels.count
    }
}
