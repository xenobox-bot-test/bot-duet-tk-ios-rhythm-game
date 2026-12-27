import SwiftUI

struct SongRecordView: View {
    let record: SongRecord

    var body: some View {
        List {
            ForEach(record.levels) { level in
                Section(level.title) {
                    if level.runs.isEmpty {
                        Text(level.emptyText)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(level.runs.enumerated()), id: \.offset) { index, run in
                            row(for: run, place: index + 1)
                        }
                    }
                }
            }
        }
        .navigationTitle(record.song.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(for run: RankedRun, place: Int) -> some View {
        HStack(spacing: 12) {
            Text("\(place)")
                .bold()
                .frame(width: 18)
            Text(run.score.formatted())
            Text(run.rank)
                .bold()
                .foregroundStyle(run.rank == GameResult.Rank.s.rawValue ? Color.yellow : .secondary)
            Spacer()
            Text(run.date?.formatted(.dateTime.month().day()) ?? "")
                .foregroundStyle(.secondary)
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}
