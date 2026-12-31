import SwiftUI

struct HUDView: View {
    let board: ScoreBoard
    let chase: String?
    let scoreToBeat: Int
    let isAhead: Bool
    let isFever: Bool
    let feverLeft: FeverLeft?
    let progress: Double
    let mistakes: [Double]
    let reachedBefore: Double?
    let feverSpot: Double?
    let survival: String?
    let watching: Watching?
    let hidesScore: Bool
    let rankTarget: String?
    let onTakeOver: () -> Void
    let onNextMistake: (() -> Void)?
    let isSlow: Bool
    let onToggleSpeed: () -> Void
    let onStepBack: () -> Void
    let onPracticeHere: (() -> Void)?
    let onPause: () -> Void
    @State private var pops = false
    @Environment(\.accessibilityReduceMotion) private var systemReducesMotion
    @Environment(\.calmsMotion) private var calmsMotion

    private var reduceMotion: Bool {
        systemReducesMotion || calmsMotion
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 14) {
                HealthBar(health: board.health)
                Button(action: onPause) {
                    Image(systemName: "pause.fill")
                        .font(.title3)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("일시정지")
                .accessibilityIdentifier("pause")
            }
            if let watching {
                VStack(spacing: 8) {
                    HStack {
                        Label(watching.title, systemImage: "play.rectangle.fill")
                            .foregroundStyle(Color.accentColor)
                        Spacer()
                        Button(watching.leaveTitle, action: onTakeOver)
                            .accessibilityIdentifier("take-over")
                    }
                    HStack {
                        Button(action: onStepBack) {
                            Image(systemName: "gobackward.5")
                        }
                        .accessibilityLabel("5초 뒤로")
                        .accessibilityIdentifier("step-back")
                        Button(action: onToggleSpeed) {
                            Image(systemName: isSlow ? "hare.fill" : "tortoise.fill")
                        }
                        .accessibilityLabel(isSlow ? "원래 속도로 보기" : "절반 속도로 보기")
                        .accessibilityIdentifier("replay-speed")
                        if let onNextMistake {
                            Button("다음 실수", action: onNextMistake)
                                .accessibilityIdentifier("next-mistake")
                        }
                        Spacer()
                        if let onPracticeHere {
                            Button("여기부터 연습", action: onPracticeHere)
                                .accessibilityHint("조금 앞에서부터 직접 해 봐요. 기록되지 않아요")
                                .accessibilityIdentifier("practice-here")
                        }
                    }
                }
                .font(.subheadline.bold())
                .buttonStyle(.bordered)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }
            Group {
                SongProgressBar(
                    progress: progress,
                    mistakes: mistakes,
                    reachedBefore: reachedBefore,
                    feverSpot: feverSpot
                )
                if !hidesScore {
                    scoreRow
                }
                if !hidesScore, let chase {
                    Text(chase)
                        .font(.caption.bold())
                        .monospacedDigit()
                        .foregroundStyle(chaseColor)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("chase")
                }
                if let rankTarget {
                    Text(rankTarget)
                        .font(.caption.bold())
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("rank-target")
                }
                if board.isFeverReady, !isFever, watching == nil {
                    Label("위로 밀면 피버!", systemImage: "bolt.fill")
                        .font(.subheadline.weight(.black))
                        .foregroundStyle(.orange)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("fever-ready")
                }
                if let survival {
                    Text(survival)
                        .font(.caption.bold())
                        .monospacedDigit()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("survival")
                }
                if !hidesScore, board.combo > 1 {
                    combo
                }
                Spacer()
            }
            .allowsHitTesting(false)
        }
        .padding(.horizontal, 20)
        .foregroundStyle(.white)
    }

    private var chaseColor: Color {
        if board.score > scoreToBeat {
            return .yellow
        }
        return isAhead ? .accentColor : .white.opacity(0.6)
    }

    private var scoreRow: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(board.score, format: .number)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .monospacedDigit()
                .accessibilityIdentifier("score")
            if survival == nil, let rank = board.liveRank {
                Text(rank.rawValue)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(board.mistakes == 0 ? Color.yellow : .white.opacity(0.7))
                    .accessibilityLabel("지금 \(rank.rawValue)등급\(board.mistakes == 0 ? ", 실수 없음" : "")")
                    .accessibilityIdentifier("live-rank")
            }
            Spacer()
            if board.multiplier > 1 {
                Text("×\(board.multiplier)")
                    .font(.headline)
                    .foregroundStyle(Color.accentColor)
            }
            FeverGauge(progress: board.feverProgress, left: feverLeft)
        }
    }

    private var combo: some View {
        VStack(spacing: 0) {
            Text("\(board.combo)")
                .font(.system(size: 48, weight: .black, design: .rounded))
                .monospacedDigit()
            Text("COMBO")
                .font(.caption.bold())
            MultiplierBar(progress: board.multiplierProgress, next: board.nextMultiplier)
                .padding(.top, 4)
            if let streak = board.perfectStreakText {
                Text(streak)
                    .font(.caption.bold())
                    .monospacedDigit()
                    .foregroundStyle(.yellow)
                    .padding(.top, 4)
                    .accessibilityIdentifier("perfect-streak")
            }
        }
        .opacity(0.8)
        .scaleEffect(pops ? 1.15 : 1)
        .padding(.top, 24)
        .onChange(of: board.combo) {
            guard !reduceMotion else {
                return
            }
            pops = true
            withAnimation(.easeOut(duration: 0.18)) {
                pops = false
            }
        }
    }
}

private struct MultiplierBar: View {
    let progress: Double
    let next: Int?

    var body: some View {
        HStack(spacing: 5) {
            Capsule()
                .fill(.white.opacity(0.2))
                .frame(width: 60, height: 4)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: 60 * progress, height: 4)
                }
            Text(next.map { "×\($0)" } ?? "최대")
                .font(.caption2.bold())
                .monospacedDigit()
        }
        .accessibilityElement()
        .accessibilityLabel("다음 배율")
        .accessibilityValue(
            next.map { "×\($0)까지 \(progress.formatted(.percent.precision(.fractionLength(0))))" } ?? "최대 배율"
        )
        .accessibilityIdentifier("next-multiplier")
    }
}

private struct FeverGauge: View {
    static let activeWidth: CGFloat = 80

    let progress: Double
    let left: FeverLeft?

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "bolt.fill")
                .font(.caption)
            if let left {
                VStack(alignment: .leading, spacing: 3) {
                    Text("FEVER ×\(ScoreBoard.feverBonus)")
                        .font(.subheadline.weight(.black))
                    Capsule()
                        .fill(.white.opacity(0.15))
                        .frame(width: Self.activeWidth, height: 4)
                        .overlay(alignment: .leading) {
                            Capsule().frame(width: Self.activeWidth * left.ratio, height: 4)
                        }
                }
            } else {
                Capsule()
                    .fill(.white.opacity(0.15))
                    .frame(width: 56, height: 6)
                    .overlay(alignment: .leading) {
                        Capsule().frame(width: 56 * progress, height: 6)
                    }
            }
        }
        .foregroundStyle(left != nil || progress > 0 ? Color.orange : .white.opacity(0.4))
        .accessibilityElement()
        .accessibilityLabel("피버")
        .accessibilityValue(left?.spokenText ?? progress.formatted(.percent.precision(.fractionLength(0))))
        .accessibilityIdentifier("fever")
    }
}

private struct SongProgressBar: View {
    let progress: Double
    let mistakes: [Double]
    let reachedBefore: Double?
    let feverSpot: Double?

    private var hasPassed: Bool {
        reachedBefore.map { progress > $0 } ?? false
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Rectangle().fill(.white.opacity(0.12))
                Rectangle()
                    .fill(hasPassed ? Color.yellow : .white.opacity(0.7))
                    .frame(width: proxy.size.width * progress)
                ForEach(Array(mistakes.enumerated()), id: \.offset) { _, mark in
                    Rectangle()
                        .fill(.red)
                        .frame(width: 3)
                        .offset(x: (proxy.size.width - 3) * mark)
                }
                if let reachedBefore {
                    Image(systemName: "flag.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(hasPassed ? Color.yellow : .white)
                        .offset(x: proxy.size.width * reachedBefore, y: -9)
                }
                if let feverSpot {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.orange.opacity(progress > feverSpot ? 0.35 : 1))
                        .offset(x: proxy.size.width * feverSpot - 4, y: 10)
                }
            }
        }
        .frame(height: 4)
        .accessibilityElement()
        .accessibilityLabel("곡 진행")
        .accessibilityValue(value)
        .accessibilityIdentifier("progress")
    }
}

private extension SongProgressBar {
    var value: String {
        let percent = progress.formatted(.percent.precision(.fractionLength(0)))
        return reachedBefore == nil ? percent : "\(percent)\(hasPassed ? ", 지난 기록을 넘었어요" : "")"
    }
}

private struct HealthBar: View {
    let health: Int

    private var fraction: Double {
        Double(health) / Double(ScoreBoard.maximumHealth)
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.15))
                Capsule()
                    .fill(health > ScoreBoard.dangerHealth ? Color.accentColor : .red)
                    .frame(width: proxy.size.width * fraction)
            }
        }
        .frame(height: 8)
        .animation(.easeOut(duration: 0.15), value: health)
        .accessibilityElement()
        .accessibilityLabel("체력")
        .accessibilityValue("\(health)")
        .accessibilityIdentifier("health")
    }
}
