import AVFoundation
import SwiftUI

struct RootView: View {
    @State private var flow = RootView.makeFlow()

    private static func makeFlow() -> AppFlow {
        AppFlow(
            selectionStore: SelectionStore(),
            runStore: SavedRunStore(),
            friendRunStore: .friends,
            reminders: LiveReminderCenter(),
            preview: LiveSongPreview(),
            makeFeedback: { LiveFeedback(song: $0, settings: $1) }
        )
    }

    private func restore(_ data: Data) {
        guard let backup = Backup(data: data) else {
            return
        }
        flow.showSelection()
        backup.restore()
        flow = Self.makeFlow()
        flow.resetReminders()
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch flow.screen {
            case .select:
                SongSelectView(flow: flow, onRestore: restore)
            case .playing(let session):
                GameView(
                    session: session,
                    settings: $flow.settings,
                    skin: flow.skin,
                    tint: flow.tint,
                    onFinish: { flow.finish(cleared: $0) },
                    onRestart: { flow.restart() },
                    onQuit: { flow.leaveGame() },
                    backdrop: flow.backdrop,
                    onTakeOver: { session.isDemo ? flow.start() : flow.leaveGame() },
                    onPracticeHere: flow.isDueling ? nil : { flow.practiceFromHere() },
                    onNextMistake: { flow.skipToNextMistake() },
                    onToggleSpeed: { flow.toggleSlowView() },
                    onStepBack: { flow.stepBack() },
                    showsTarget: true
                )
                    .id(ObjectIdentifier(session))
            case .practice(let practice):
                PracticeView(
                    practice: practice,
                    settings: $flow.settings,
                    skin: flow.skin,
                    tint: flow.tint,
                    onStart: { flow.startFirstSong() },
                    onReturn: { flow.restart() },
                    onQuit: { flow.showSelection() }
                )
            case .calibration(let calibration):
                CalibrationView(
                    calibration: calibration,
                    settings: $flow.settings,
                    skin: flow.skin,
                    tint: flow.tint,
                    onApply: { flow.applyCalibration() },
                    onQuit: { flow.showSelection() }
                )
            case .innerBeat(let test):
                InnerBeatView(
                    test: test,
                    settings: $flow.settings,
                    skin: flow.skin,
                    tint: flow.tint,
                    best: flow.stats.bestInnerBeat,
                    onQuit: { flow.showSelection() }
                )
            case .result(let result):
                ResultView(
                    result: result,
                    skin: flow.skin,
                    settings: $flow.settings,
                    nextSong: flow.nextSong,
                    canReplay: flow.canReplay,
                    onReplay: { flow.watchReplay() },
                    onRetry: { flow.restart() },
                    onChangeDifficulty: { flow.startCurrentSong(on: $0) },
                    onTurbo: { flow.startTurbo($0) },
                    onNextSong: { flow.startNextSong() },
                    onSelectSong: { flow.showSelection() },
                    onPracticeSection: { flow.startSection(at: $0) },
                    onRepeatPart: { flow.repeatPart() },
                    onPracticeLane: { flow.practiceWeakLane() },
                    onPracticeObstacle: { flow.practiceHardestObstacle() },
                    onPlayWholeSong: { flow.startWholeSong() },
                    onRaceStronger: { flow.raceStronger() },
                    memo: flow.memo(for: result.song),
                    onMemo: result.canKeepMemo ? { flow.save(memo: $0, for: result.song) } : nil
                )
            case .course(let run):
                CourseResultView(
                    run: run,
                    onContinue: { flow.continueCourse() },
                    onRetry: { flow.restart() },
                    onPractice: { flow.startAlone($0) },
                    onSelectSong: { flow.showSelection() }
                )
            case .duel(let duel):
                DuelView(
                    duel: duel,
                    history: flow.duelHistory.text(for: duel),
                    onName: { flow.nameDuelist($0, $1) },
                    onLength: { flow.setDuel($0) },
                    onContinue: { flow.continueDuel(boostingLoser: $0) },
                    onSelectSong: { flow.showSelection() }
                )
            }
        }
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
        .environment(\.calmsMotion, flow.settings.calmsMotion)
        .onReceive(
            NotificationCenter.default
                .publisher(for: AVAudioSession.routeChangeNotification)
                .receive(on: RunLoop.main)
        ) { _ in
            flow.adapt(to: .current)
        }
        .onAppear {
            flow.adapt(to: .current)
            flow.refreshReminders()
            if LaunchOptions.showsPractice {
                flow.startPractice(autoPlays: true)
            } else if LaunchOptions.autoPlays {
                flow.startDemo(LaunchOptions.demoSong)
            }
        }
        .onOpenURL { url in
            if let link = WidgetLink(url: url) {
                ShortcutInbox.shared.ask(for: GameShortcut(link: link))
            }
        }
        .onChange(of: flow.keepsScreenOn, initial: true) { _, keepsScreenOn in
            UIApplication.shared.isIdleTimerDisabled = keepsScreenOn
        }
        .onChange(of: ShortcutInbox.shared.pending, initial: true) {
            if let shortcut = ShortcutInbox.shared.take() {
                flow.open(shortcut)
            }
        }
    }
}

#Preview {
    RootView()
}
