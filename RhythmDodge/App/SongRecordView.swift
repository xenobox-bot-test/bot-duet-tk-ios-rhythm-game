import SwiftUI

struct SongRecordView: View {
    let record: SongRecord
    let plays: Int
    let trend: (Song, Difficulty) -> SongTrend?
    let rival: (Song, Difficulty) -> Int?
    let onRival: (Song, Difficulty, Int?) -> Void
    let onMemo: (String) -> Void
    let onPractice: (PracticePart) -> Void
    let hasReplay: (Song, Difficulty) -> Bool
    let onReplay: (Song, Difficulty) -> Void
    let settings: GameSettings
    @State private var memo: String
    @State private var practiceRate = 1.0

    init(
        record: SongRecord,
        plays: Int,
        trend: @escaping (Song, Difficulty) -> SongTrend?,
        rival: @escaping (Song, Difficulty) -> Int?,
        onRival: @escaping (Song, Difficulty, Int?) -> Void,
        memo: String,
        onMemo: @escaping (String) -> Void,
        onPractice: @escaping (PracticePart) -> Void,
        hasReplay: @escaping (Song, Difficulty) -> Bool,
        onReplay: @escaping (Song, Difficulty) -> Void,
        settings: GameSettings
    ) {
        self.record = record
        self.plays = plays
        self.trend = trend
        self.rival = rival
        self.onRival = onRival
        self.onMemo = onMemo
        self.onPractice = onPractice
        self.hasReplay = hasReplay
        self.onReplay = onReplay
        self.settings = settings
        _memo = State(initialValue: memo)
    }

    var body: some View {
        List {
            if plays > 0 {
                Label("지금까지 \(plays.formatted())번 했어요", systemImage: "play.fill")
                    .accessibilityIdentifier("song-plays")
            }
            Label("멜로디는 \((settings.melody ?? record.song.instrument).title) 소리예요", systemImage: "music.note")
                .accessibilityIdentifier("song-instrument")
            Label("길이는 \(record.song.lengthText), 빠르기는 \(record.song.tempoText)", systemImage: "metronome")
                .accessibilityIdentifier("song-length")
            Label {
                TextField("메모 남기기 (시작할 때 보여요)", text: $memo)
                    .submitLabel(.done)
                    .onChange(of: memo) {
                        onMemo(memo)
                    }
                    .accessibilityIdentifier("memo-field")
            } icon: {
                Image(systemName: "note.text")
            }
            Picker(selection: $practiceRate) {
                ForEach(PracticeSpeed.rates, id: \.self) { rate in
                    Text(PracticeSpeed.name(for: rate)).tag(rate)
                }
            } label: {
                Label("골라서 연습할 때 속도", systemImage: "tortoise.fill")
            }
            .accessibilityIdentifier("practice-rate")
            ForEach(record.levels) { level in
                section(level.title, for: level, of: record.song)
            }
            ForEach(record.turboLevels) { level in
                section("터보 · \(level.title)", for: level, of: record.song.turbo ?? record.song)
            }
        }
        .scrollDismissesKeyboard(.immediately)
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
            NavigationLink {
                ChartMapView(
                    title: "\(song.title) · \(level.difficulty.title)",
                    makeMap: { map(of: song, level.difficulty) },
                    colors: settings.noteColors,
                    shape: settings.noteShape
                )
            } label: {
                Label("노트 미리 보기", systemImage: "map")
            }
            .accessibilityIdentifier("map-\(song.original == nil ? "" : "turbo-")\(level.difficulty.rawValue)")
            Menu {
                let parts = PracticePart.parts(of: song, level.difficulty)
                Section("여기부터 끝까지") {
                    ForEach(parts) { part in
                        Button(part.title) {
                            onPractice(part.played(at: practiceRate))
                        }
                    }
                }
                Section("이 부분만") {
                    ForEach(parts) { part in
                        Button(part.onlyTitle) {
                            onPractice(part.only.played(at: practiceRate))
                        }
                    }
                }
            } label: {
                Label("골라서 연습하기", systemImage: "repeat")
            }
            .accessibilityIdentifier("practice-\(song.original == nil ? "" : "turbo-")\(level.difficulty.rawValue)")
            if level.runs.isEmpty {
                Text(level.emptyText)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(level.runs.enumerated()), id: \.offset) { index, run in
                    row(for: run, place: index + 1)
                }
                if hasReplay(song, level.difficulty) {
                    Button {
                        onReplay(song, level.difficulty)
                    } label: {
                        Label("최고 기록 다시 보기", systemImage: "play.rectangle")
                    }
                    .accessibilityIdentifier("best-replay-\(song.original == nil ? "" : "turbo-")\(level.difficulty.rawValue)")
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
            if song.original == nil {
                RivalField(score: rival(song, level.difficulty)) {
                    onRival(song, level.difficulty, $0)
                }
                .accessibilityIdentifier("rival-\(level.difficulty.rawValue)")
            }
        }
    }

    private func map(of song: Song, _ difficulty: Difficulty) -> ChartMap {
        let chart = Chart(playing: song, difficulty: difficulty)
        return ChartMap(chart: settings.mirrorsLanes ? chart.mirrored() : chart)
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

private struct RivalField: View {
    let onSave: (Int?) -> Void
    @State private var text: String

    init(score: Int?, onSave: @escaping (Int?) -> Void) {
        self.onSave = onSave
        _text = State(initialValue: score.map(String.init) ?? "")
    }

    var body: some View {
        LabeledContent {
            TextField("없음", text: $text)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
        } label: {
            Label("친구 점수", systemImage: "person.2.fill")
        }
        .onChange(of: text) {
            onSave(FriendTarget(text: text)?.score)
        }
    }
}
