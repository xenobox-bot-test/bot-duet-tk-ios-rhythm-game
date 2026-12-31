import SwiftUI
import UniformTypeIdentifiers

struct StatsView: View {
    let stats: PlayerStats
    let progress: PlayerProgress
    let records: [SongRecord]
    let skin: PlayerSkin
    let tint: PlayerTint
    let rival: (Song, Difficulty) -> Int?
    let onRival: (Song, Difficulty, Int?) -> Void
    let memo: (Song) -> String?
    let onMemo: (Song, String) -> Void
    let onPractice: (PracticePart) -> Void
    let hasRecords: (Song) -> Bool
    let onForget: (Song) -> Void
    let mistakes: (Song, Difficulty) -> MistakeMap?
    let sharedRun: (Song, Difficulty) -> SharedRun?
    let onFriendRun: (Data) -> SharedRun?
    let hasReplay: (Song, Difficulty) -> Bool
    let onReplay: (Song, Difficulty) -> Void
    let onPracticeObstacle: (NoteGuide) -> Void
    let settings: GameSettings
    @Binding var weeklyGoal: WeeklyGoal
    @Binding var chosenTitle: String?
    @State private var card: Image?
    @State private var pasteResult = "친구가 공유한 결과 글을 복사한 뒤 눌러 보세요"
    @State private var picksRun = false
    @State private var runResult = "친구가 보낸 파일을 고르면 그림자와 함께 달려요"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if stats.plays == 0 {
                    ContentUnavailableView(
                        "아직 기록이 없어요",
                        systemImage: "chart.bar.fill",
                        description: Text("한 곡을 끝내면 여기에 쌓여요")
                    )
                } else {
                    list
                }
            }
            .navigationTitle("내 기록")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") {
                        dismiss()
                    }
                    .accessibilityIdentifier("stats-done")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func yearSection(for review: YearReview) -> some View {
        Section(review.title) {
            row("한 해 동안 플레이", "\(review.plays.formatted())판", icon: "party.popper.fill")
                .accessibilityIdentifier("year-plays")
            row("가장 많이 한 달", review.busiestText, icon: "calendar")
            row("플레이한 달", "\(review.activeMonths)달", icon: "checkmark.circle.fill")
            ShareLink(item: review.shareText(favorite: stats.favorite?.song)) {
                Label("돌아보기 공유", systemImage: "square.and.arrow.up")
            }
            .accessibilityIdentifier("share-year")
        }
    }

    private var list: some View {
        List {
            let level = PlayerLevel(stats: stats)
            let title = PlayerSummary(stats: stats, progress: progress, chosenTitle: chosenTitle).title
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(title.text)
                        .font(.headline)
                    ProgressView(value: level.progress)
                        .accessibilityHidden(true)
                    Text(level.goalText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("stats-level")
                Picker("칭호", selection: $chosenTitle) {
                    Text("레벨에 맞게").tag(String?.none)
                    ForEach(title.choices, id: \.self) { choice in
                        Text(choice).tag(String?.some(choice))
                    }
                }
                .accessibilityIdentifier("player-title")
                shareLink
            } footer: {
                Text("Perfect 1, 클리어 30, 풀콤보 50, 피버 20, 미션 \(PlayerLevel.missionReward)(하루 미션을 모두 끝내면 \(PlayerLevel.missionBonus) 더), 아슬아슬하게 피하기 2씩 경험치가 쌓여요. 업적을 얻으면 그 이름을 칭호로 쓸 수 있어요.")
            }
            Section {
                row("플레이한 판", "\(stats.plays.formatted())판", icon: "play.fill")
                row("플레이한 시간", stats.timeText, icon: "clock.fill")
                if let favorite = stats.favorite {
                    row("가장 많이 한 곡", "\(favorite.song.title) \(favorite.plays.formatted())번", icon: "heart.fill")
                }
                row("클리어", "\(stats.clears.formatted())번", icon: "checkmark.seal.fill")
                row(
                    "클리어 비율",
                    stats.clearRate.formatted(.percent.precision(.fractionLength(0))),
                    icon: "percent"
                )
            } footer: {
                Text("도중에 그만둔 판은 세지 않아요. 실패 없이 하기로 한 판은 클리어에 넣지 않아요.")
            }
            if let review = stats.yearReview(on: .now) {
                yearSection(for: review)
            }
            let calendar = stats.playCalendar(endingOn: .now)
            if calendar.activeDays > 0 {
                Section(calendar.summary) {
                    PlayCalendarView(calendar: calendar)
                        .padding(.vertical, 6)
                    Label(calendar.weekText, systemImage: "calendar")
                        .font(.subheadline)
                        .accessibilityIdentifier("week-text")
                    if let streak = calendar.streakText {
                        Label(streak, systemImage: "flame.fill")
                            .font(.subheadline)
                            .accessibilityIdentifier("stats-streak")
                    }
                    Picker("한 주에 플레이할 날", selection: $weeklyGoal) {
                        ForEach(WeeklyGoal.allCases) { goal in
                            Text(goal.title).tag(goal)
                        }
                    }
                    .accessibilityIdentifier("weekly-goal-picker")
                    if let text = weeklyGoal.text(for: calendar) {
                        Text(text)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if let monthly = stats.monthlyPlays(endingOn: .now) {
                Section("달마다 플레이한 판") {
                    MonthlyPlaysView(monthly: monthly)
                        .padding(.vertical, 6)
                    Text(monthly.text)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            if stats.accuracyTrend.count > 1 {
                Section("최근 \(stats.accuracyTrend.count)판 정확도") {
                    AccuracyChart(accuracies: stats.accuracyTrend)
                        .padding(.vertical, 6)
                }
            }
            let averages = Difficulty.allCases.compactMap { difficulty in
                stats.averageAccuracy(on: difficulty).map { (difficulty: difficulty, accuracy: $0) }
            }
            if !averages.isEmpty {
                Section {
                    ForEach(averages, id: \.difficulty) { average in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(average.difficulty.title)
                                Spacer()
                                Text(average.accuracy, format: .percent.precision(.fractionLength(1)))
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                            ProgressView(value: average.accuracy)
                                .accessibilityHidden(true)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("average-\(average.difficulty.rawValue)")
                    }
                } header: {
                    Text("난이도별 평균 정확도")
                } footer: {
                    Text("곡마다 최근 \(SongTrend.limit)판까지 넣어 계산해요.")
                }
            }
            if let rhythm = stats.dayRhythm {
                Section {
                    ForEach(rhythm.parts) { part in
                        row(
                            "\(part.part.title) \(part.part.hours)",
                            part.accuracy.formatted(.percent.precision(.fractionLength(1))),
                            icon: part.part.icon
                        )
                        .accessibilityIdentifier("day-part-\(part.part.rawValue)")
                    }
                } header: {
                    Text(rhythm.text)
                } footer: {
                    Text("시간대마다의 평균 정확도예요. \(DayPart.shownPlays)판 이상 한 시간대만 나와요.")
                }
            }
            Section {
                row("최대 콤보", stats.bestCombo.formatted(), icon: "flame.fill")
                row("Perfect", "\(stats.perfects.formatted())개", icon: "star.fill")
                row("가장 긴 연속 Perfect", "\(stats.bestPerfectStreak.formatted())번", icon: "sparkles")
                row("풀콤보", "\(stats.fullCombos.formatted())번", icon: "crown.fill")
                row("피버", "\(stats.fevers.formatted())번", icon: "bolt.fill")
                row("코스 완주", "\(stats.courseClears.formatted())번", icon: "flag.checkered")
                row("터보 클리어", "\(stats.turboClears.formatted())번", icon: "hare.fill")
                row("노트 숨기고 클리어", "\(stats.hiddenClears.formatted())번", icon: "eye.slash.fill")
                row("엄격한 판정으로 클리어", "\(stats.strictClears.formatted())번", icon: "ruler.fill")
                row("노트 섞고 클리어", "\(stats.shuffledClears.formatted())번", icon: "shuffle")
                row("체력 \(ScoreBoard.dangerHealth) 이하에서 살아나 클리어", "\(stats.narrowClears.formatted())번", icon: "heart.fill")
                row("장애물을 모두 피하고 클리어", "\(stats.untouchedClears.formatted())번", icon: "figure.run")
                row("가장 길게 이어서 플레이", "\(stats.bestDayStreak.formatted())일", icon: "calendar.badge.checkmark")
                row("추천 곡을 깬 날", "\(stats.picks.formatted())일", icon: "star.circle.fill")
                row("미션을 모두 끝낸 날", "\(stats.missionDays.formatted())일", icon: "checklist.checked")
                row("끝낸 미션", "\(stats.missions.formatted())개", icon: "checklist")
                row("끝없는 도전 최고 기록", Endless.timeText(stats.longestEndless), icon: "infinity")
                row("아슬아슬하게 피함", "\(stats.closeDodges.formatted())번", icon: "wind")
                if let record = stats.computerRecord {
                    row("컴퓨터와 겨루기", record, icon: "cpu")
                }
            }
            obstacles
            recentPlays
            Section("친구와 겨루기") {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("친구 결과 붙여넣기")
                        Text(pasteResult)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    PasteButton(payloadType: String.self) { @Sendable texts in
                        Task { @MainActor in
                            save(pasted: texts)
                        }
                    }
                    .labelStyle(.iconOnly)
                    .accessibilityIdentifier("paste-rival")
                }
                Button {
                    picksRun = true
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("친구가 보낸 판 가져오기")
                        Text(runResult)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityIdentifier("import-run")
                .fileImporter(isPresented: $picksRun, allowedContentTypes: [.propertyList]) { result in
                    read(result)
                }
            }
            Section("곡별 기록") {
                ForEach(records) { record in
                    NavigationLink {
                        SongRecordView(
                            record: record,
                            plays: stats.plays(of: record.song),
                            trend: { stats.trend(of: $0, on: $1) },
                            rival: rival,
                            onRival: onRival,
                            memo: memo(record.song) ?? "",
                            onMemo: { onMemo(record.song, $0) },
                            onPractice: {
                                onPractice($0)
                                dismiss()
                            },
                            hasRecords: hasRecords(record.song),
                            onForget: {
                                onForget(record.song)
                                dismiss()
                            },
                            mistakes: mistakes,
                            sharedRun: sharedRun,
                            hasReplay: hasReplay,
                            onReplay: {
                                onReplay($0, $1)
                                dismiss()
                            },
                            settings: settings
                        )
                    } label: {
                        HStack {
                            Text(record.song.title)
                            Spacer()
                            RankStrip(overview: record.overview)
                        }
                    }
                    .accessibilityIdentifier("record-\(record.id)")
                }
            }
            Section {
                ForEach(Achievement.nearestFirst(with: stats, progress)) { achievement in
                    row(for: achievement)
                }
            } header: {
                Text("업적 \(Achievement.earned(with: stats, progress).count)/\(Achievement.allCases.count)")
            } footer: {
                Text("거의 다 된 업적부터 나와요. 이미 얻은 업적은 아래에 있어요.")
            }
        }
    }

    @ViewBuilder
    private var obstacles: some View {
        let troubles = stats.obstacleTroubles
        if !troubles.isEmpty {
            Section {
                ForEach(troubles) { trouble in
                    Button {
                        onPracticeObstacle(trouble.guide)
                        dismiss()
                    } label: {
                        HStack {
                            Text(trouble.guide.title)
                                .foregroundStyle(.white)
                            Spacer()
                            Text("\(trouble.hits.formatted())번")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                            Image(systemName: "play.fill")
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                    }
                    .accessibilityHint("이것만 따로 연습해요")
                    .accessibilityIdentifier("obstacle-\(trouble.guide.rawValue)")
                }
            } header: {
                Text("많이 부딪힌 장애물")
            } footer: {
                Text("하나를 누르면 그것만 따로 연습해요. 이 기능이 생긴 뒤에 한 판부터 세요.")
            }
        }
    }

    @ViewBuilder
    private var recentPlays: some View {
        if !stats.recentPlays.isEmpty {
            Section("최근에 한 판") {
                ForEach(Array(stats.recentPlays.enumerated()), id: \.offset) { _, play in
                    HStack(spacing: 14) {
                        Text(play.rank)
                            .font(.title3.bold())
                            .foregroundStyle(play.rank == GameResult.Rank.s.rawValue ? Color.yellow : Color.accentColor)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(play.title)
                            Text(play.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(play.date, format: .dateTime.month().day())
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .monospacedDigit()
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func read(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else {
            return
        }
        let isScoped = url.startAccessingSecurityScopedResource()
        defer {
            if isScoped {
                url.stopAccessingSecurityScopedResource()
            }
        }
        let shared = (try? Data(contentsOf: url)).flatMap(onFriendRun)
        runResult = shared?.savedText ?? "리듬 회피에서 보낸 판이 아니에요"
    }

    private func save(pasted texts: [String]) {
        guard let invite = texts.lazy.compactMap(RivalInvite.init(text:)).first else {
            pasteResult = "이 글에는 겨룰 수 있는 곡 결과가 없어요"
            return
        }
        onRival(invite.song, invite.difficulty, invite.score)
        pasteResult = invite.savedText
    }

    @ViewBuilder
    private var shareLink: some View {
        let summary = PlayerSummary(stats: stats, progress: progress, chosenTitle: chosenTitle)
        Group {
            if let card {
                ShareLink(
                    item: card,
                    message: Text(summary.shareText),
                    preview: SharePreview(summary.title.text, image: card)
                ) {
                    shareLabel
                }
            } else {
                ShareLink(item: summary.shareText) {
                    shareLabel
                }
            }
        }
        .accessibilityIdentifier("share-player")
        .task(id: chosenTitle) {
            card = PlayerCard.image(for: summary, skin: skin, tint: tint).map { Image(uiImage: $0) }
        }
    }

    private var shareLabel: some View {
        Label("내 카드 공유하기", systemImage: "square.and.arrow.up")
    }

    private func row(for achievement: Achievement) -> some View {
        let count = achievement.count(in: stats, progress)
        let isEarned = count >= achievement.target
        return HStack(spacing: 14) {
            Image(systemName: isEarned ? achievement.icon : "lock.fill")
                .foregroundStyle(isEarned ? Color.yellow : .secondary)
                .frame(width: 26)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(achievement.title)
                    .foregroundStyle(isEarned ? .primary : .secondary)
                Text(achievement.requirement)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !isEarned, achievement.target > 1 {
                    ProgressView(value: Double(count), total: Double(achievement.target))
                        .accessibilityHidden(true)
                }
            }
            Spacer()
            Text(isEarned ? "달성" : "\(count.formatted())/\(achievement.target.formatted())")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(isEarned ? Color.yellow : .secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("achievement-\(achievement.rawValue)")
    }

    private func row(_ title: String, _ value: String, icon: String) -> some View {
        LabeledContent {
            Text(value)
                .monospacedDigit()
        } label: {
            Label(title, systemImage: icon)
        }
    }
}
