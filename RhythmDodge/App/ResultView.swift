import SwiftUI

struct ResultView: View {
    let result: GameResult
    let onRetry: () -> Void
    let onSelectSong: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            VStack(spacing: 6) {
                Text(result.cleared ? "클리어" : "실패")
                    .font(.title2.bold())
                    .accessibilityIdentifier("outcome")
                Text("\(result.song.title) · \(result.difficulty.title)")
                    .foregroundStyle(.secondary)
            }
            Text(result.rank.rawValue)
                .font(.system(size: 96, weight: .black, design: .rounded))
                .foregroundStyle(result.cleared ? Color.accentColor : .red)
                .accessibilityIdentifier("rank")
            Text(result.board.score, format: .number)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .monospacedDigit()
                .accessibilityIdentifier("final-score")
            Text(result.isNewRecord ? "신기록!" : "최고 점수 \(result.best.formatted())")
                .font(.headline)
                .foregroundStyle(result.isNewRecord ? Color.accentColor : .secondary)
                .accessibilityIdentifier("best-score")

            Grid(horizontalSpacing: 32, verticalSpacing: 10) {
                row("정확도", result.board.accuracy.formatted(.percent.precision(.fractionLength(1))))
                row("최대 콤보", "\(result.board.maxCombo)")
                row("Perfect", "\(result.board.count(of: .perfect))")
                row("Good", "\(result.board.count(of: .good))")
                row("Miss", "\(result.board.count(of: .miss))")
                row("장애물 충돌", "\(result.board.obstacleHits)")
                row("빠름 · 느림", "\(result.board.earlyCount) · \(result.board.lateCount)")
                if let text = result.timingSummary {
                    row("평균 타이밍", text)
                }
            }
            Spacer()
            VStack(spacing: 12) {
                Button(action: onRetry) {
                    Text("다시 하기").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(.black)
                .accessibilityIdentifier("retry")
                Button(action: onSelectSong) {
                    Text("곡 선택").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("select-song")
            }
            .controlSize(.large)
        }
        .padding(24)
    }

    private func row(_ title: String, _ value: String) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(.secondary)
                .gridColumnAlignment(.leading)
            Text(value)
                .monospacedDigit()
                .gridColumnAlignment(.trailing)
        }
    }
}
