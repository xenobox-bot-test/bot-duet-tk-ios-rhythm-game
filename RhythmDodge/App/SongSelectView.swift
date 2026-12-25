import SwiftUI

struct SongSelectView: View {
    @Bindable var flow: AppFlow

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Rhythm Dodge")
                    .font(.largeTitle.bold())
                Text("박자에 맞춰 레인을 탭하고, 빨간 장애물은 피하세요")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 12) {
                ForEach(Song.library) { song in
                    SongRow(song: song, best: flow.best(for: song), isSelected: song == flow.song) {
                        flow.song = song
                    }
                }
            }

            Picker("난이도", selection: $flow.difficulty) {
                ForEach(Difficulty.allCases) { difficulty in
                    Text(difficulty.title).tag(difficulty)
                }
            }
            .pickerStyle(.segmented)

            Spacer()

            Button {
                flow.start()
            } label: {
                Text("시작")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .foregroundStyle(.black)
            .accessibilityIdentifier("start")
        }
        .padding(24)
    }
}

private struct SongRow: View {
    let song: Song
    let best: Int
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(song.title)
                        .font(.headline)
                    Text("\(Int(song.beatsPerMinute)) BPM")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if best > 0 {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("최고 점수")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(best, format: .number)
                            .font(.subheadline.bold())
                            .monospacedDigit()
                    }
                }
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
            }
            .padding(16)
            .background(.white.opacity(isSelected ? 0.14 : 0.06), in: .rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("song-\(song.id)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
