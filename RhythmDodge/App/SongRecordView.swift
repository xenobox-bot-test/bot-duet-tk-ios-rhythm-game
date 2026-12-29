import SwiftUI

struct SongRecordView: View {
    let record: SongRecord
    let plays: Int
    let trend: (Song, Difficulty) -> SongTrend?

    var body: some View {
        List {
            if plays > 0 {
                Label("지금까지 \(plays.formatted())번 했어요", systemImage: "play.fill")
                    .accessibilityIdentifier("song-plays")
            }
            Label("멜로디는 \(record.song.instrument.title) 소리예요", systemImage: "music.note")
                .accessibilityIdentifier("song-instrument")
            Label("길이는 \(record.song.lengthText), 빠르기는 \(record.song.tempoText)", systemImage: "metronome")
                .accessibilityIdentifier("song-length")
            ForEach(record.levels) { level in
                section(level.title, for: level, of: record.song)
            }
            ForEach(record.turboLevels) { level in
                section("터보 · \(level.title)", for: level, of: record.song.turbo ?? record.song)
            }
        }
        .navigationTitle(record.song.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ title: String, for level: SongRecord.Level, of song: Song) -> some View {
        Section(title) {
            ChartDensityView(
                song: song,
                difficulty: level.difficulty,
                farthestPercent: level.runs.isEmpty ? level.farthestPercent : nil
            )
            if level.runs.isEmpty {
                Text(level.emptyText)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(level.runs.enumerated()), id: \.offset) { index, run in
                    row(for: run, place: index + 1)
                }
            }
            if let recent = trend(song, level.difficulty) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(recent.text)
                        .font(.subheadline)
                    AccuracyChart(accuracies: recent.accuracies)
                }
                .padding(.vertical, 6)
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
