import GameController
import SpriteKit
import SwiftUI

struct GameView: View {
    let session: GameSession
    @Binding var settings: GameSettings
    let onRestart: () -> Void
    let onQuit: () -> Void
    let onTakeOver: () -> Void
    let onPracticeHere: (() -> Void)?
    let onNextMistake: () -> Void
    let onToggleSpeed: () -> Void
    let onStepBack: () -> Void
    let showsTarget: Bool
    @State private var scene: GameScene
    @Environment(\.scenePhase) private var scenePhase

    init(
        session: GameSession,
        settings: Binding<GameSettings>,
        skin: PlayerSkin,
        tint: PlayerTint,
        onFinish: @escaping (Bool) -> Void,
        onRestart: @escaping () -> Void,
        onQuit: @escaping () -> Void,
        backdrop: Backdrop? = nil,
        onTakeOver: @escaping () -> Void = {},
        onPracticeHere: (() -> Void)? = nil,
        onNextMistake: @escaping () -> Void = {},
        onToggleSpeed: @escaping () -> Void = {},
        onStepBack: @escaping () -> Void = {},
        showsTarget: Bool = false
    ) {
        self.session = session
        _settings = settings
        self.onRestart = onRestart
        self.onQuit = onQuit
        self.onTakeOver = onTakeOver
        self.onPracticeHere = onPracticeHere
        self.onNextMistake = onNextMistake
        self.onToggleSpeed = onToggleSpeed
        self.onStepBack = onStepBack
        self.showsTarget = showsTarget
        let scene = GameScene(
            session: session,
            size: CGSize(width: 390, height: 844),
            skin: skin,
            tint: tint,
            backdrop: backdrop ?? settings.wrappedValue.backdrop.resolved(for: nil),
            backdropLight: settings.wrappedValue.backdropLight,
            noteSize: settings.wrappedValue.noteSize,
            noteShape: settings.wrappedValue.noteShape,
            playerSize: settings.wrappedValue.playerSize,
            hitEffect: settings.wrappedValue.hitEffect,
            moveTrail: settings.wrappedValue.moveTrail,
            judgementText: settings.wrappedValue.judgementText,
            hitLine: settings.wrappedValue.hitLine,
            side: settings.wrappedValue.playSide,
            noteColors: settings.wrappedValue.noteColors,
            showsTimingBar: settings.wrappedValue.showsTimingBar,
            showsBeatLines: settings.wrappedValue.showsBeatLines,
            showsFireworks: settings.wrappedValue.showsFireworks,
            showsTimingRing: settings.wrappedValue.showsTimingRing,
            tintsOffbeats: settings.wrappedValue.tintsOffbeats,
            showsBigCombo: settings.wrappedValue.showsBigCombo && !settings.wrappedValue.hidesScore,
            slidesToDodge: settings.wrappedValue.slidesToDodge,
            holiday: Holiday(date: .now),
            reducesMotion: UIAccessibility.isReduceMotionEnabled || settings.wrappedValue.calmsMotion
        )
        scene.onFinish = onFinish
        _scene = State(initialValue: scene)
    }

    private var rankTargetText: String? {
        guard showsTarget, !session.isEndless, session.watching == nil else {
            return nil
        }
        return settings.rankTarget.text(for: session.board, noteCount: session.noteCount)
    }

    var body: some View {
        ZStack {
            SpriteView(scene: scene, preferredFramesPerSecond: 120)
                .ignoresSafeArea()
            EdgeGlow(isVisible: session.isFever && !session.board.isInDanger, color: .orange)
            EdgeGlow(isVisible: session.board.isInDanger, color: .red)
            HUDView(
                board: session.board,
                chase: session.chaseText,
                scoreToBeat: session.target?.score ?? session.best,
                isAhead: session.isAhead,
                isFever: session.isFever,
                feverLeft: session.feverLeft,
                progress: session.progress,
                mistakes: session.mistakeMarks,
                reachedBefore: session.reachedBefore,
                feverSpot: session.feverSpot,
                survival: session.survivalText,
                watching: session.watching,
                hidesScore: settings.hidesScore,
                rankTarget: rankTargetText,
                onTakeOver: onTakeOver,
                onNextMistake: session.nextMistakeStart == nil ? nil : onNextMistake,
                isSlow: session.viewRate < 1,
                onToggleSpeed: onToggleSpeed,
                onStepBack: onStepBack,
                onPracticeHere: session.practiceStart == nil ? nil : onPracticeHere,
                onPause: { session.pause() }
            )
            if let intro = session.intro, session.state.phase == .running {
                IntroBanner(intro: intro)
                    .transition(.opacity)
            }
            if settings.countsIn, session.state.phase == .running, let number = session.countInNumber {
                Text("\(number)")
                    .font(.system(size: 88, weight: .black, design: .rounded))
                    .opacity(0.45)
                    .padding(.top, 260)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            if session.state.phase == .paused {
                PauseMenu(
                    isInterrupted: session.isInterrupted,
                    status: session.statusText,
                    settings: $settings,
                    onResume: { session.resume() },
                    onPracticeHere: session.practiceStart == nil ? nil : onPracticeHere,
                    onRestart: onRestart,
                    onQuit: onQuit
                )
            }
            if let countdown = session.countdown {
                Text("\(countdown)")
                    .font(.system(size: 120, weight: .black, design: .rounded))
                    .accessibilityIdentifier("countdown")
            }
        }
        .animation(.easeOut(duration: 0.3), value: session.intro)
        .onAppear {
            KeyboardPlay.connect(to: scene)
            GamepadPlay.connect(to: scene)
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .GCControllerDidConnect).receive(on: RunLoop.main)
        ) { _ in
            GamepadPlay.connect(to: scene)
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .GCKeyboardDidConnect).receive(on: RunLoop.main)
        ) { _ in
            KeyboardPlay.connect(to: scene)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                session.pause()
            }
        }
    }
}

private struct IntroBanner: View {
    let intro: GameSession.Intro

    var body: some View {
        VStack(spacing: 6) {
            Text(intro.title)
                .font(.system(.largeTitle, design: .rounded, weight: .black))
                .multilineTextAlignment(.center)
            Text(intro.detail)
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            if let memo = intro.memo {
                Label(memo, systemImage: "note.text")
                    .font(.subheadline.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("song-memo")
            }
            if let hint = intro.hint {
                Label(hint, systemImage: "lightbulb.fill")
                    .font(.headline)
                    .foregroundStyle(.yellow)
                    .padding(.top, 8)
            }
        }
        .padding(24)
        .frame(maxHeight: .infinity, alignment: .center)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("intro")
    }
}

private struct PauseMenu: View {
    let isInterrupted: Bool
    let status: String
    @Binding var settings: GameSettings
    let onResume: () -> Void
    let onPracticeHere: (() -> Void)?
    let onRestart: () -> Void
    let onQuit: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 12) {
                Text("일시정지")
                    .font(.title.bold())
                Text(status)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("pause-status")
                if isInterrupted {
                    Label("소리 연결이 바뀌어서 멈췄어요", systemImage: "headphones")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("interrupted")
                }
                Button(action: onResume) {
                    Text("계속하기").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(.black)
                .padding(.top, 12)
                .accessibilityIdentifier("resume")
                if let onPracticeHere {
                    Button(action: onPracticeHere) {
                        Text("여기부터 연습하기").frame(maxWidth: .infinity)
                    }
                    .accessibilityHint("이번 판은 기록되지 않아요")
                    .accessibilityIdentifier("practice-here")
                }
                Button(action: onRestart) {
                    Text("다시 시작").frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("restart")
                Button(action: onQuit) {
                    Text("그만하기").frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("quit")
                HStack(spacing: 12) {
                    soundButton("음악", icon: "music.note", isOn: $settings.playsMusic)
                        .accessibilityIdentifier("pause-music")
                    soundButton("효과음", icon: "speaker.wave.2.fill", isOn: $settings.playsEffects)
                        .accessibilityIdentifier("pause-effects")
                    soundButton("진동", icon: "iphone.radiowaves.left.and.right", isOn: $settings.usesHaptics)
                        .accessibilityIdentifier("pause-haptics")
                }
                .padding(.top, 20)
                Toggle("점수 숨기기", isOn: $settings.hidesScore)
                    .font(.subheadline.bold())
                    .toggleStyle(.switch)
                    .accessibilityIdentifier("pause-hides-score")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .padding(40)
        }
    }

    private func soundButton(_ title: String, icon: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title3)
                    .frame(height: 24)
                Text(title)
                    .font(.caption.bold())
            }
            .frame(maxWidth: .infinity)
        }
        .toggleStyle(.button)
    }
}
