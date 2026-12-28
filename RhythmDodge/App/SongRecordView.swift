import SwiftUI

struct SongRecordView: View {
    let record: SongRecord
    let plays: Int

    var body: some View {
        List {
            if plays > 0 {
                Label("지금까지 \(plays.formatted())번 했어요", systemImage: "play.fill")
                    .accessibilityIdentifier("song-plays")
            }
            Label("멜로디는 \(record.song.instrument.title) 소리예요", systemImage: "music.note")
                .accessibilityIdentifier("song-instrument")
            ForEach(record.levels) { level in
                section(level.title, for: level)
            }
            ForEach(record.turboLevels) { level in
                section("터보 · \(level.title)", for: level)
            }
        }
        .navigationTitle(record.song.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ title: String, for level: SongRecord.Level) -> some View {
        Section(title) {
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
