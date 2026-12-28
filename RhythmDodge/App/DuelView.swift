import SwiftUI

struct DuelView: View {
    let duel: Duel
    let onContinue: () -> Void
    let onSelectSong: () -> Void

    var body: some View {
        ScrollView {
            summary
                .padding(24)
                .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            actions
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(.black)
        }
    }

    private var summary: some View {
        VStack(spacing: 16) {
            Image(systemName: duel.isFinished ? "trophy.fill" : "person.2.fill")
                .font(.system(size: 56))
                .foregroundStyle(duel.isFinished ? Color.yellow : Color.accentColor)
                .accessibilityHidden(true)
            Text(duel.outcomeText)
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("duel-outcome")
            Text(duel.detailText)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("duel-detail")
            Text("\(duel.song.title) · \(duel.difficulty.title)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(alignment: .top, spacing: 12) {
                ForEach(Duel.players, id: \.self) { player in
                    card(for: player)
                }
            }
            if let series = duel.seriesText {
                Text(series)
                    .font(.headline)
                    .monospacedDigit()
                    .accessibilityIdentifier("duel-series")
            }
            Text("둘이서 겨룬 판은 기록에 남지 않아요")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func card(for player: Int) -> some View {
        VStack(spacing: 8) {
            Text("\(player)번")
                .font(.headline)
            if let result = duel.result(of: player) {
                Text(result.board.score, format: .number)
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("정확도 \(result.board.accuracy.formatted(.percent.precision(.fractionLength(1))))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("최대 \(result.board.maxCombo)콤보")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("–")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(.white.opacity(duel.winner == player ? 0.18 : 0.08), in: .rect(cornerRadius: 14))
        .overlay {
            if duel.winner == player {
                RoundedRectangle(cornerRadius: 14).stroke(.yellow, lineWidth: 2)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("duel-player-\(player)")
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button(action: onContinue) {
                Text(duel.isFinished ? "한 판 더" : "\(duel.player)번 시작").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(.black)
            .accessibilityHint(duel.isFinished ? "이번에는 순서를 바꿔요" : "")
            .accessibilityIdentifier("duel-continue")
            Button(action: onSelectSong) {
                Text("곡 선택").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("duel-select-song")
        }
        .controlSize(.large)
    }
}
