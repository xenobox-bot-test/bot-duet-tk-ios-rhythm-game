import SwiftUI

struct SongSelectView: View {
    @Bindable var flow: AppFlow
    let onRestore: (Data) -> Void
    @State private var showsSettings = false
    @State private var showsSkins = false
    @State private var showsStats = false
    @State private var chosenPart: PracticePart?
    @State private var startsLater: (() -> Void)?
    @State private var wantsCalibration = false
    @State private var chosenGuide: NoteGuide?
    @State private var chosenBackup: Data?
    @State private var showsCourses = false
    @State private var chosenCourse: Course?
    @State private var showsWordSong = false
    @State private var showsPastDailies = false
    @State private var chosenDaily: PastDaily?
    @State private var chosenWordSong: Song?
    @State private var chosenDuelSong: Song?
    @State private var friendTarget: FriendTarget?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ScrollView {
            content
                .padding(24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            actions
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(.black)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                flow.stopPreview()
            }
        }
        .sheet(isPresented: $showsSkins) {
            SkinPickerView(flow: flow)
        }
        .sheet(isPresented: $showsCourses, onDismiss: startChosenCourse) {
            CourseListView(
                weekly: WeeklyCourse(date: .now),
                difficulty: flow.difficulty,
                customSongIDs: flow.customSongIDs,
                customName: flow.customCourseName,
                best: { flow.best(for: $0) },
                pinned: flow.pinnedCourse,
                weak: flow.weakCourse,
                timeCourse: { flow.timeCourse(minutes: $0) },
                onMakeCustom: { flow.makeCustomCourse(of: $0, name: $1) }
            ) {
                chosenCourse = $0
            }
        }
        .sheet(isPresented: $showsWordSong, onDismiss: startChosenWordSong) {
            WordSongView(recent: flow.recentWords, difficulty: flow.difficulty, best: { flow.best(for: $0) }) {
                chosenWordSong = $0
                friendTarget = $1
            } onDuel: {
                chosenDuelSong = $0
            }
        }
        .sheet(isPresented: $showsPastDailies, onDismiss: startChosenDaily) {
            PastDailyView(days: flow.pastDailies(on: .now), months: flow.dailyMonths(on: .now)) {
                chosenDaily = $0
            }
        }
        .sheet(isPresented: $showsStats, onDismiss: startChosenPart) {
            StatsView(
                stats: flow.stats,
                progress: flow.progress,
                records: flow.songRecords,
                skin: flow.skin,
                tint: flow.tint,
                rival: { flow.rival(for: $0, difficulty: $1) },
                onRival: { flow.save(rival: $2, for: $0, difficulty: $1) },
                memo: { flow.memo(for: $0) },
                onMemo: { flow.save(memo: $1, for: $0) },
                onPractice: { chosenPart = $0 },
                hasRecords: { flow.hasRecords(of: $0) },
                onForget: { flow.forgetRecords(of: $0) },
                mistakes: { flow.mistakes(in: $0, $1) },
                sharedRun: { flow.sharedRun(of: $0, $1) },
                onFriendRun: { flow.addFriendRun(from: $0) },
                hasReplay: { flow.bestRun(of: $0, $1) != nil },
                onReplay: { song, difficulty in
                    startsLater = { flow.watchBest(of: song, difficulty) }
                },
                onPracticeObstacle: { guide in
                    startsLater = { flow.startPractice(of: guide) }
                },
                settings: flow.settings,
                weeklyGoal: $flow.settings.weeklyGoal,
                chosenTitle: $flow.settings.chosenTitle
            )
        }
        .sheet(isPresented: $showsSettings, onDismiss: startChosenPractice) {
            SettingsView(settings: $flow.settings, isReminderDenied: flow.isReminderDenied) {
                wantsCalibration = true
            } onPractice: {
                chosenGuide = $0
            } onRestore: {
                chosenBackup = $0
            }
        }
    }

    private func startChosenCourse() {
        guard let course = chosenCourse else {
            return
        }
        chosenCourse = nil
        flow.start(course)
    }

    private func startChosenDaily() {
        guard let daily = chosenDaily else {
            return
        }
        chosenDaily = nil
        flow.start(daily)
    }

    private func startChosenWordSong() {
        if let song = chosenDuelSong {
            chosenDuelSong = nil
            flow.startWordDuel(song)
            return
        }
        guard let song = chosenWordSong else {
            return
        }
        chosenWordSong = nil
        flow.startWordSong(song, target: friendTarget)
    }

    private func startChosenPart() {
        if let part = chosenPart {
            chosenPart = nil
            flow.practice(part)
        } else if let startsLater {
            self.startsLater = nil
            startsLater()
        }
    }

    private func startChosenPractice() {
        if let data = chosenBackup {
            chosenBackup = nil
            onRestore(data)
            return
        }
        if let guide = chosenGuide {
            chosenGuide = nil
            flow.startPractice(of: guide)
            return
        }
        guard wantsCalibration else {
            return
        }
        wantsCalibration = false
        flow.startCalibration()
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Rhythm Dodge")
                        .font(.largeTitle.bold())
                    Spacer()
                    Button {
                        showsSkins = true
                    } label: {
                        Image(systemName: "paintbrush.fill")
                            .font(.title2)
                            .frame(width: 44, height: 44)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("플레이어 꾸미기")
                    .accessibilityIdentifier("skins")
                    Button {
                        showsSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.title2)
                            .frame(width: 44, height: 44)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("설정")
                    .accessibilityIdentifier("settings")
                }
                TimelineView(.everyMinute) { context in
                    if let countdown = HolidayCountdown(date: context.date), !flow.isNewcomer {
                        Label(countdown.text, systemImage: countdown.icon)
                            .font(.subheadline.bold())
                            .foregroundStyle(.pink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .accessibilityIdentifier("holiday-countdown")
                    } else if let holiday = Holiday(date: context.date), !flow.isNewcomer {
                        Label(holiday.greeting, systemImage: holiday.icon)
                            .font(.subheadline.bold())
                            .foregroundStyle(.pink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .accessibilityIdentifier("holiday")
                    } else {
                        Text(
                            flow.isNewcomer
                                ? "박자에 맞춰 레인을 탭하고, X 표시 블록은 피하세요"
                                : MissionStatus.progressText(for: flow.missions(on: context.date))
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("tagline")
                    }
                }
                if !flow.isNewcomer {
                    LevelRow(title: flow.playerTitle)
                }
            }

            TimelineView(.everyMinute) { context in
                DailyCard(status: flow.dailyStatus(on: context.date), date: context.date) {
                    flow.startDaily(on: context.date)
                } onShowPast: {
                    showsPastDailies = true
                }
            }

            VStack(spacing: 12) {
                HStack {
                    Menu {
                        Picker("곡 순서", selection: $flow.songOrder.animation()) {
                            ForEach(SongOrder.allCases) { order in
                                Text(order.title).tag(order)
                            }
                        }
                        Picker(selection: $flow.songFilter.animation()) {
                            ForEach(flow.songFilters) { filter in
                                Text(filter.title).tag(filter)
                            }
                        } label: {
                            Label("골라 보기", systemImage: "line.3.horizontal.decrease.circle")
                        }
                        .pickerStyle(.menu)
                    } label: {
                        Label(flow.songFilter == .all ? "곡" : flow.songFilter.title, systemImage: "arrow.up.arrow.down")
                            .font(.headline)
                            .frame(minHeight: 32)
                            .contentShape(.rect)
                    }
                    .accessibilityLabel("곡 순서, \(flow.songOrder.title), \(flow.songFilter.title)")
                    .accessibilityIdentifier("song-order")
                    Button {
                        withAnimation {
                            flow.togglePin()
                        }
                    } label: {
                        Label(
                            flow.isPinned(flow.song) ? "고정 풀기" : "고른 곡 위로",
                            systemImage: flow.isPinned(flow.song) ? "pin.slash" : "pin"
                        )
                        .font(.subheadline)
                    }
                    .accessibilityIdentifier("pin")
                    Button {
                        flow.selectRandom()
                    } label: {
                        Label("아무 곡", systemImage: "shuffle")
                            .font(.subheadline)
                    }
                    .accessibilityHint("다른 곡 하나를 골라요")
                    .accessibilityIdentifier("random-song")
                    Spacer()
                    Text(flow.clearProgressText)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("clear-progress")
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                if flow.nextGoal != nil || flow.turboSong != nil {
                    HStack(spacing: 12) {
                        if let goal = flow.nextGoal {
                            goalButton(for: goal)
                        } else {
                            Spacer()
                        }
                        if let turbo = flow.turboSong {
                            turboButton(for: turbo)
                        }
                    }
                }
                let newSongs = flow.newSongIDs
                ForEach(flow.songs) { song in
                    SongRow(
                        song: song,
                        level: flow.level(of: song),
                        best: flow.best(for: song),
                        rank: flow.bestRank(for: song),
                        turboRank: flow.turboRank(for: song),
                        overview: flow.rankOverview(for: song),
                        badge: flow.comboBadge(for: song),
                        farthestPercent: flow.farthestPercent(for: song),
                        rivalGap: flow.rivalGap(for: song),
                        rankGap: flow.songOrder == .closest ? flow.rankGap(for: song) : nil,
                        isPinned: flow.isPinned(song),
                        isPick: flow.isPick(song),
                        isNew: newSongs.contains(song.id),
                        isSelected: song == flow.song,
                        isPreviewing: song == flow.previewedSong
                    ) {
                        flow.select(song)
                    }
                    .contextMenu {
                        ForEach(flow.actions(for: song)) { action in
                            if action == .race {
                                raceMenu(for: song)
                            } else {
                                Button {
                                    withAnimation {
                                        flow.perform(action, on: song)
                                    }
                                } label: {
                                    Label(action.title, systemImage: action.icon)
                                }
                            }
                        }
                    }
                }
            }

            VStack(spacing: 12) {
                ModeButton(
                    title: Endless.title,
                    detail: flow.bestEndlessText.map { "최고 기록 \($0)" } ?? "갈수록 어려워지는 곡에서 오래 버티기",
                    icon: "infinity"
                ) {
                    flow.startEndless()
                }
                .accessibilityIdentifier("endless")
                HStack(spacing: 12) {
                    ModeButton(
                        title: "단어 곡",
                        detail: "나만의 곡 만들기",
                        icon: "character.cursor.ibeam",
                        isCompact: true
                    ) {
                        showsWordSong = true
                    }
                    .accessibilityIdentifier("word-song")
                    ModeButton(
                        title: InnerBeat.title,
                        detail: flow.stats.bestInnerBeat.map { "최고 \($0)ms 차이" } ?? "음악 없이 박자 지키기",
                        icon: "metronome.fill",
                        isCompact: true
                    ) {
                        flow.startInnerBeat()
                    }
                    .accessibilityIdentifier("inner-beat")
                }
            }

            TimelineView(.everyMinute) { context in
                MissionCard(
                    missions: flow.missions(on: context.date),
                    weeklyGoal: flow.weeklyGoalText(on: context.date),
                    streak: flow.stats.playCalendar(endingOn: context.date).streakText,
                    today: flow.stats.daySummary(on: context.date)
                )
            }

            HStack(spacing: 12) {
                Button {
                    showsCourses = true
                } label: {
                    Label("코스", systemImage: "flag.checkered")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("courses")
                Button {
                    showsStats = true
                } label: {
                    Label("내 기록", systemImage: "chart.bar.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("stats")
                Button {
                    flow.startDuel()
                } label: {
                    Label("둘이서", systemImage: "person.2.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                }
                .accessibilityLabel("둘이서 겨루기")
                .accessibilityHint("고른 곡을 번갈아 하고 점수를 겨뤄요")
                .accessibilityIdentifier("duel")
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
    }

    private func raceMenu(for song: Song) -> some View {
        Menu {
            ForEach(ComputerRival.ranks, id: \.self) { rank in
                Button(ComputerRival.title(for: rank, matching: flow.bestRank(for: song))) {
                    flow.race(on: song, against: rank)
                }
            }
        } label: {
            Label(SongAction.race.title, systemImage: SongAction.race.icon)
        }
    }

    private func goalButton(for goal: NextGoal) -> some View {
        Button {
            if flow.song != goal.song {
                flow.select(goal.song)
            }
        } label: {
            Label(goal.text, systemImage: "target")
                .font(.subheadline.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                .contentShape(.rect)
        }
        .accessibilityHint("이 곡을 골라요")
        .accessibilityIdentifier("next-goal")
    }

    private func turboButton(for turbo: Song) -> some View {
        Button {
            flow.startTurbo(flow.song)
        } label: {
            Label("터보", systemImage: "hare.fill")
                .font(.subheadline.bold())
                .frame(minHeight: 32)
                .contentShape(.rect)
        }
        .fixedSize()
        .accessibilityLabel("\(turbo.title) 시작, \(turbo.tempoText)")
        .accessibilityHint("고른 곡을 더 빠르게 해요")
        .accessibilityIdentifier("turbo")
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Picker("난이도", selection: $flow.difficulty) {
                ForEach(Difficulty.allCases) { difficulty in
                    Text(difficulty.title).tag(difficulty)
                }
            }
            .pickerStyle(.segmented)

            startButtons
                .controlSize(.large)
        }
    }

    @ViewBuilder
    private var startButtons: some View {
        if flow.isNewcomer {
            practiceButton(title: "처음이신가요? 연습하기")
            HStack(spacing: 12) {
                demoButton
                startButton
            }
        } else {
            HStack(spacing: 12) {
                practiceButton(title: "연습")
                    .fixedSize(horizontal: true, vertical: false)
                demoButton
                startButton
            }
        }
    }

    private func practiceButton(title: String) -> some View {
        Button {
            flow.startPractice()
        } label: {
            Label(title, systemImage: "graduationcap.fill")
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("practice")
    }

    private var demoButton: some View {
        Button {
            flow.watchDemo()
        } label: {
            Text("시범")
                .font(.subheadline.bold())
        }
        .buttonStyle(.bordered)
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel("시범 보기")
        .accessibilityIdentifier("demo")
    }

    private var startButton: some View {
        Button {
            flow.start()
        } label: {
            Text("\(flow.song.title) 시작")
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .foregroundStyle(.black)
        .accessibilityIdentifier("start")
    }
}

private struct ModeButton: View {
    let title: String
    let detail: String
    let icon: String
    var isCompact = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: isCompact ? 8 : 14) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(isCompact ? 1 : nil)
                .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                if !isCompact {
                    Image(systemName: "play.fill")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .background(Color.white.opacity(0.06), in: .rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

private struct LevelRow: View {
    let title: PlayerTitle

    var body: some View {
        HStack(spacing: 10) {
            Text(title.text)
                .font(.subheadline.bold())
                .foregroundStyle(Color.accentColor)
                .fixedSize()
            ProgressView(value: title.level.progress)
        }
        .accessibilityElement()
        .accessibilityLabel(title.spokenText)
        .accessibilityIdentifier("level")
    }
}

private struct SongRow: View {
    let song: Song
    let level: Int
    let best: Int
    let rank: GameResult.Rank?
    let turboRank: GameResult.Rank?
    let overview: RankOverview
    let badge: ComboBadge?
    let farthestPercent: Int?
    let rivalGap: Int?
    let rankGap: RankGap?
    let isPinned: Bool
    let isPick: Bool
    let isNew: Bool
    let isSelected: Bool
    let isPreviewing: Bool
    let onSelect: () -> Void

    private var caption: String {
        rankGap?.text ?? rivalGap.map { "친구까지 \($0.formatted())" } ?? "최고 점수"
    }

    var body: some View {
        Button(action: onSelect) {
            HStack {
                Capsule()
                    .fill(Color(hue: song.hue, saturation: 0.78, brightness: 0.95))
                    .frame(width: 4, height: 34)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(song.title)
                            .font(.headline)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        RankStrip(overview: overview)
                    }
                    HStack(spacing: 6) {
                        if isPinned {
                            Image(systemName: "pin.fill")
                                .foregroundStyle(Color.accentColor)
                                .accessibilityLabel("고정됨")
                        }
                        if isPick {
                            Label("추천 +\(DailyPick.reward)", systemImage: "star.fill")
                                .labelStyle(.titleAndIcon)
                                .bold()
                                .foregroundStyle(.yellow)
                                .accessibilityLabel("오늘의 추천 곡, 깨면 경험치 \(DailyPick.reward)")
                        }
                        if isNew {
                            Text(NewSongs.text)
                                .bold()
                                .foregroundStyle(.green)
                                .accessibilityLabel("아직 안 해 본 새 곡")
                        }
                        Text("난도 \(level) · \(song.tempoText)")
                        if let badge {
                            Text(badge.rawValue)
                                .bold()
                                .foregroundStyle(.yellow)
                        }
                        if let turboRank {
                            HStack(spacing: 2) {
                                Image(systemName: "hare.fill")
                                Text(turboRank.rawValue)
                                    .bold()
                            }
                            .foregroundStyle(turboRank == .s ? .yellow : Color.accentColor)
                            .accessibilityElement()
                            .accessibilityLabel("터보 \(turboRank.rawValue)등급")
                        }
                        if isPreviewing {
                            Label("미리듣기", systemImage: "speaker.wave.2.fill")
                                .foregroundStyle(Color.accentColor)
                                .symbolEffect(.variableColor.iterative)
                        }
                    }
                    .font(.caption)
                    .lineLimit(1)
                    .foregroundStyle(.secondary)
                }
                Spacer()
                if best > 0 {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(caption)
                            .font(.caption2)
                            .foregroundStyle(rivalGap == nil && rankGap == nil ? Color.secondary : .orange)
                        Text(best, format: .number)
                            .font(.subheadline.bold())
                            .monospacedDigit()
                    }
                } else if let farthestPercent {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("가장 멀리")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text("\(farthestPercent)%")
                            .font(.subheadline.bold())
                            .monospacedDigit()
                    }
                }
                if let rank {
                    Text(rank.rawValue)
                        .font(.system(.title2, design: .rounded, weight: .black))
                        .foregroundStyle(rank == .s ? .yellow : Color.accentColor)
                        .frame(minWidth: 24)
                        .accessibilityLabel("\(rank.rawValue)등급")
                }
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
            }
            .padding(16)
            .background(.white.opacity(isSelected ? 0.14 : 0.06), in: .rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("song-\(song.id)")
        .accessibilityValue(isPreviewing ? "미리듣기 재생 중" : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
