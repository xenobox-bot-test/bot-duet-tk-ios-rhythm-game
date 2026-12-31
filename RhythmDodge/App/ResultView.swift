import SwiftUI

struct ResultView: View {
    let result: GameResult
    let skin: PlayerSkin
    @Binding var settings: GameSettings
    let nextSong: Song
    let canReplay: Bool
    let onReplay: () -> Void
    let onRetry: () -> Void
    let onChangeDifficulty: (Difficulty) -> Void
    let onTurbo: (Song) -> Void
    let onNextSong: () -> Void
    let onSelectSong: () -> Void
    let onPracticeSection: (Double) -> Void
    let onRepeatPart: () -> Void
    let onPracticeLane: () -> Void
    let onPracticeObstacle: () -> Void
    let onPlayWholeSong: () -> Void
    let onRaceStronger: () -> Void
    let memo: String?
    let onMemo: ((String) -> Void)?
    @State private var memoText = ""
    @State private var writesMemo = false
    @State private var appliedOffset: Int?
    @State private var appliedFix: TipFix?
    @State private var isRevealed = false
    @State private var playOnSeconds: Int?
    @State private var card: Image?
    @AppStorage("result.details") private var showsDetails = false
    @Environment(\.accessibilityReduceMotion) private var systemReducesMotion
    @Environment(\.calmsMotion) private var calmsMotion
    @Environment(\.scenePhase) private var scenePhase

    private var reduceMotion: Bool {
        systemReducesMotion || calmsMotion
    }

    var body: some View {
        ScrollView {
            summary
                .padding(24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            actions
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(.black)
        }
        .overlay {
            if result.confettiCount > 0, !reduceMotion {
                ConfettiView(confetti: Confetti(count: result.confettiCount, seed: UInt64(result.board.score)))
            }
        }
        .sensoryFeedback(trigger: isRevealed) { _, _ in
            settings.usesHaptics && result.deservesCelebration ? .success : nil
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0).onChanged { _ in
                playOnSeconds = nil
            },
            including: playOnSeconds == nil ? .subviews : .all
        )
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                playOnSeconds = nil
            }
        }
        .task {
            await playOn()
        }
        .onAppear {
            card = ResultCard.image(for: result, skin: skin).map { Image(uiImage: $0) }
            withAnimation(reduceMotion ? nil : .spring(duration: 0.6, bounce: 0.25)) {
                isRevealed = true
            }
        }
    }

    private func playOn() async {
        guard settings.playsOn, result.canPlayOn else {
            return
        }
        for left in (1...GameResult.playOnSeconds).reversed() {
            playOnSeconds = left
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled, playOnSeconds == left else {
                return
            }
        }
        onNextSong()
    }

    private var summary: some View {
        VStack(spacing: 14) {
            VStack(spacing: 6) {
                Text(result.outcomeText)
                    .font(.title2.bold())
                    .accessibilityIdentifier("outcome")
                Text(result.subtitle)
                    .foregroundStyle(.secondary)
                if let challenges = PlayChallenge.text(for: result.challenges) {
                    Text(challenges)
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                        .accessibilityIdentifier("challenges")
                }
            }
            Text(result.rank.rawValue)
                .font(.system(size: 80, weight: .black, design: .rounded))
                .foregroundStyle(result.rank == .failed ? .red : Color.accentColor)
                .scaleEffect(isRevealed ? 1 : 0.4)
                .opacity(isRevealed ? 1 : 0)
                .accessibilityIdentifier("rank")
            Text(isRevealed ? result.board.score : 0, format: .number)
                .contentTransition(.numericText(value: Double(isRevealed ? result.board.score : 0)))
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .monospacedDigit()
                .accessibilityIdentifier("final-score")
            if let percent = result.reachedPercent {
                VStack(spacing: 6) {
                    ProgressView(value: Double(percent), total: 100)
                        .tint(.red)
                        .accessibilityHidden(true)
                    Text("곡의 \(percent)%까지 갔어요")
                        .font(.subheadline.bold())
                        .accessibilityIdentifier("reached")
                }
                .frame(maxWidth: 260)
            }
            HStack(spacing: 10) {
                Text(result.recordText)
                    .foregroundStyle(result.isNewRecord || result.isFarthest ? Color.accentColor : .secondary)
                    .accessibilityIdentifier("best-score")
                if let badge = result.comboBadge {
                    Text("\(badge.rawValue)!")
                        .foregroundStyle(.yellow)
                        .accessibilityIdentifier("full-combo")
                }
            }
            .font(.headline)
            if result.clearsPick {
                Label(DailyPick.clearText, systemImage: "star.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.yellow)
                    .accessibilityIdentifier("pick-clear")
            }
            if let first = result.firstClearText {
                Label(first, systemImage: "flag.checkered")
                    .font(.subheadline.bold())
                    .foregroundStyle(.green)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityIdentifier("first-clear")
            }
            if let narrow = result.narrowClearText {
                Label(narrow, systemImage: "heart.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.red)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityIdentifier("narrow-clear")
            }
            if let untouched = result.untouchedText {
                Label(untouched, systemImage: "figure.run")
                    .font(.subheadline.bold())
                    .foregroundStyle(.cyan)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityIdentifier("untouched-clear")
            }
            if let holiday = result.holiday, let text = result.holidayText {
                Label(text, systemImage: holiday.icon)
                    .font(.subheadline.bold())
                    .foregroundStyle(.pink)
                    .accessibilityIdentifier("holiday-clear")
            }
            if let streak = result.dayStreakText {
                Label(streak, systemImage: "flame.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.orange)
                    .accessibilityIdentifier("day-streak")
            }
            if let achieved = settings.rankTarget.resultText(for: result) {
                Label(achieved, systemImage: "target")
                    .font(.subheadline.bold())
                    .foregroundStyle(.yellow)
                    .accessibilityIdentifier("rank-target-reached")
            }
            if let target = result.target {
                Label(target.resultText(for: result.board.score), systemImage: "person.2.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(result.board.score > target.score ? Color.yellow : .secondary)
                    .accessibilityIdentifier("friend-result")
            }
            if let record = result.computerRecord {
                Text("컴퓨터와 지금까지 \(record)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("computer-record")
            }
            if let rival = result.strongerRival {
                sectionButton("\(rival.rawValue)등급 컴퓨터에 도전", icon: "cpu", action: onRaceStronger)
                    .accessibilityIdentifier("race-stronger")
            }

            if result.suggestedDifficulty != nil || result.suggestedTurbo != nil {
                HStack(spacing: 10) {
                    if let difficulty = result.suggestedDifficulty {
                        sectionButton(
                            result.cleared ? "\(difficulty.title)에 도전하기" : "\(difficulty.title)으로 해 보기",
                            icon: result.cleared ? "arrow.up.circle.fill" : "arrow.down.circle.fill"
                        ) {
                            onChangeDifficulty(difficulty)
                        }
                        .accessibilityIdentifier("change-difficulty")
                    }
                    if let turbo = result.suggestedTurbo {
                        sectionButton("더 빠르게", icon: "hare.fill") {
                            onTurbo(result.song)
                        }
                        .accessibilityLabel("\(turbo.title), \(turbo.tempoText)")
                        .accessibilityIdentifier("turbo")
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }

            if let clean = CleanStreak.text(for: result.cleanRuns, rate: result.sectionRate) {
                Label(clean, systemImage: "checkmark.seal.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.yellow)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityIdentifier("clean-runs")
            }

            if result.isSection {
                HStack(spacing: 10) {
                    sectionButton("처음부터 도전", icon: "arrow.counterclockwise", action: onPlayWholeSong)
                        .accessibilityIdentifier("whole-song")
                    if let rate = result.suggestedRate {
                        sectionButton(
                            PracticeSpeed.title(for: rate),
                            icon: rate > result.sectionRate ? "hare.fill" : "tortoise.fill"
                        ) {
                            onPracticeSection(rate)
                        }
                        .accessibilityLabel("구간을 \(PracticeSpeed.title(for: rate)) 연습")
                        .accessibilityIdentifier("practice-section")
                    }
                }
                if result.isChosenPart, !settings.repeatsPart {
                    sectionButton("세 번 이어서 성공할 때까지 반복", icon: "repeat", action: onRepeatPart)
                        .accessibilityHint("결과 화면 없이 바로 다시 시작해요. 설정의 조작에서 끌 수 있어요")
                        .accessibilityIdentifier("repeat-part")
                }
            } else if result.sectionStart != nil {
                HStack(spacing: 10) {
                    sectionButton("막힌 곳부터 연습", icon: "scope") {
                        onPracticeSection(1)
                    }
                    .accessibilityIdentifier("practice-section")
                    slowSectionButton
                }
            }

            if let level = result.newLevel {
                Label("레벨 업! \(level.text)", systemImage: "arrow.up.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.accentColor)
                    .accessibilityIdentifier("level-up")
            }
            if let reward = result.rewardText {
                Label(reward, systemImage: "sparkles")
                    .font(.subheadline.bold())
                    .foregroundStyle(.yellow)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityIdentifier("unlocked")
            }
            if let close = result.closeAchievement {
                VStack(spacing: 6) {
                    Label(close.text, systemImage: close.achievement.icon)
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    ProgressView(value: close.ratio)
                        .tint(.yellow)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: 260)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("close-achievement")
            }

            Text(result.summaryText)
                .font(.subheadline.bold())
                .monospacedDigit()
                .accessibilityIdentifier("summary-line")
            if let next = result.nextRankText {
                Text(next)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("next-rank")
            }
            if let tip = PlayTip.best(for: result.board) {
                tipCard(tip)
            }
            if let minutes = result.restMinutes {
                Label(RestTimer.text(minutes: minutes), systemImage: "cup.and.saucer.fill")
                    .font(.subheadline)
                    .frame(maxWidth: 320, alignment: .leading)
                    .padding(14)
                    .background(Color.white.opacity(0.06), in: .rect(cornerRadius: 14))
                    .accessibilityIdentifier("rest")
            }
            if let lane = result.practiceLane {
                sectionButton("\(lane.title) 레인 집중 연습", icon: "scope", action: onPracticeLane)
                    .accessibilityHint("이 레인에 노트가 많이 나와요. 기록되지 않아요")
                    .accessibilityIdentifier("practice-lane")
            }
            if let trouble = result.practiceObstacle {
                sectionButton(trouble.practiceTitle, icon: "scope", action: onPracticeObstacle)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityHint("이것만 따로 연습하고 곡으로 돌아와요. 기록되지 않아요")
                    .accessibilityIdentifier("practice-obstacle")
            }
            offsetSuggestion
            if result.topRuns.count > 1 {
                TopRunsView(runs: result.topRuns, place: result.place, showsTime: result.survivedSeconds != nil)
            }
            if let memo {
                Label(memo, systemImage: "note.text")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("result-memo")
            }
            HStack(spacing: 24) {
                Button {
                    withAnimation(reduceMotion ? nil : .default) {
                        showsDetails.toggle()
                    }
                } label: {
                    Label(showsDetails ? "간단히 보기" : "자세히 보기", systemImage: showsDetails ? "chevron.up" : "chevron.down")
                        .font(.subheadline.bold())
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .accessibilityIdentifier("details")
                if let onMemo {
                    memoButton(onSave: onMemo)
                }
            }
            if showsDetails {
                details
            }
            if let next = result.nextMission {
                VStack(spacing: 6) {
                    Label(next.nearText, systemImage: next.mission.kind.icon)
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    ProgressView(value: next.ratio)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: 260)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("next-mission")
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func tipCard(_ tip: PlayTip) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(tip.text, systemImage: "lightbulb.fill")
                .accessibilityIdentifier("tip")
            if let appliedFix {
                Label(appliedFix.doneText, systemImage: "checkmark")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("tip-fixed")
            } else if let fix = tip.fix(in: settings) {
                Button(fix.title) {
                    settings = fix.settings
                    appliedFix = fix
                }
                .bold()
                .accessibilityIdentifier("fix-tip")
            }
        }
        .font(.subheadline)
        .frame(maxWidth: 320, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.06), in: .rect(cornerRadius: 14))
    }

    private func memoButton(onSave: @escaping (String) -> Void) -> some View {
        Button {
            memoText = memo ?? ""
            writesMemo = true
        } label: {
            Label(memo == nil ? "메모 남기기" : "메모 고치기", systemImage: "square.and.pencil")
                .font(.subheadline.bold())
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .accessibilityIdentifier("write-memo")
        .alert("이 곡의 메모", isPresented: $writesMemo) {
            TextField("예: 후반에 왼쪽 조심", text: $memoText)
            Button("저장") {
                onSave(memoText)
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("다음에 이 곡을 시작할 때 보여 줘요.")
        }
    }

    private var details: some View {
        VStack(spacing: 14) {
            TimingChart(points: result.board.timeline)
            if let timing = result.timingSummary {
                Text("평균 타이밍 \(timing)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("timing-summary")
            }
            if let change = result.accuracyChangeText {
                Text(change)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("accuracy-change")
            }
            Grid(horizontalSpacing: 14, verticalSpacing: 8) {
                row(
                    ("정확도", result.board.accuracy.formatted(.percent.precision(.fractionLength(1)))),
                    ("최대 콤보", "\(result.board.maxCombo)")
                )
                row(
                    ("Perfect", "\(result.board.count(of: .perfect))"),
                    ("Good", "\(result.board.count(of: .good))")
                )
                row(
                    ("Miss", "\(result.board.count(of: .miss))"),
                    ("충돌 · 피함", "\(result.board.obstacleHits) · \(result.board.dodgedObstacles)")
                )
                row(
                    ("빠름 · 느림", "\(result.board.earlyCount) · \(result.board.lateCount)"),
                    ("보호막 · 아슬", "\(result.board.blockedObstacles) · \(result.board.closeDodges)")
                )
                row(
                    ("연속 Perfect", "\(result.board.bestPerfectStreak)"),
                    ("길게 누름", "\(result.board.completedHolds)")
                )
                row(
                    ("피버", "\(result.board.fevers)번"),
                    ("피버 보너스", "+\(result.board.feverPoints.formatted())")
                )
            }
            .font(.subheadline)
            LostPointsView(lost: result.board.lostPoints)
            LaneAccuracyView(board: result.board)
            if let weak = result.board.weakLane {
                Text("\(weak.lane.title) 레인에서 \(weak.misses)번 놓쳤어요")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("weak-lane")
            }
            if let hits = result.board.obstacleHitsText {
                Text(hits)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("obstacle-hits")
            }
            if let comparison = result.paceComparison {
                PaceChart(comparison: comparison)
            }
        }
    }

    private var slowSectionButton: some View {
        sectionButton("천천히", icon: "tortoise.fill") {
            onPracticeSection(Chart.slowRate)
        }
        .accessibilityLabel("천천히 구간 연습")
        .accessibilityIdentifier("practice-slowly")
    }

    private func sectionButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
        }
        .buttonStyle(.bordered)
    }

    private var actions: some View {
        VStack(spacing: 12) {
            HStack(spacing: 28) {
                shareLink
                    .accessibilityIdentifier("share")
                if canReplay {
                    Button(action: onReplay) {
                        Label("내 플레이 보기", systemImage: "play.rectangle")
                            .font(.subheadline.bold())
                    }
                    .accessibilityIdentifier("replay")
                }
            }
            if let playOnSeconds {
                Text("\(playOnSeconds)초 뒤에 \(nextSong.title) 시작 · 누르면 멈춰요")
                    .font(.subheadline.bold())
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityIdentifier("play-on")
            }
            Button(action: onRetry) {
                Text("다시 하기").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(.black)
            .accessibilityIdentifier("retry")
            HStack(spacing: 12) {
                Button(action: onSelectSong) {
                    Text("곡 선택").frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("select-song")
                Button(action: onNextSong) {
                    Label(nextSong.title, systemImage: "forward.fill")
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                }
                .accessibilityLabel("다음 곡, \(nextSong.title)")
                .accessibilityIdentifier("next-song")
            }
            .buttonStyle(.bordered)
        }
        .controlSize(.large)
    }

    @ViewBuilder
    private var shareLink: some View {
        if let card {
            ShareLink(
                item: card,
                message: Text(result.shareText),
                preview: SharePreview("\(result.song.title) \(result.rank.rawValue)등급", image: card)
            ) {
                shareLabel
            }
        } else {
            ShareLink(item: result.shareText) {
                shareLabel
            }
        }
    }

    private var shareLabel: some View {
        Label("결과 공유", systemImage: "square.and.arrow.up")
            .font(.subheadline.bold())
    }

    @ViewBuilder
    private var offsetSuggestion: some View {
        if let appliedOffset {
            Label("타이밍 보정 \(appliedOffset)ms 적용됨", systemImage: "checkmark")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        } else if let suggestion = settings.suggestedOffset(for: result.board) {
            Button("타이밍 보정 \(suggestion)ms로 맞추기") {
                settings.setInputOffset(milliseconds: suggestion)
                appliedOffset = suggestion
            }
            .font(.subheadline.bold())
            .accessibilityIdentifier("apply-offset")
        }
    }

    private func row(_ first: (String, String), _ second: (String, String)) -> some View {
        GridRow {
            ForEach([first, second], id: \.0) { title, value in
                Text(title)
                    .foregroundStyle(.secondary)
                    .gridColumnAlignment(.leading)
                Text(value)
                    .monospacedDigit()
                    .gridColumnAlignment(.trailing)
            }
        }
    }
}
