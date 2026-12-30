import SwiftUI

struct DuelView: View {
    let duel: Duel
    let history: String?
    let onName: (Int, String) -> Void
    let onLength: (DuelLength) -> Void
    let onContinue: (Bool) -> Void
    let onSelectSong: () -> Void
    @State private var boostsLoser = false
    @Environment(\.accessibilityReduceMotion) private var systemReducesMotion
    @Environment(\.calmsMotion) private var calmsMotion

    private var reduceMotion: Bool {
        systemReducesMotion || calmsMotion
    }

    var body: some View {
        ScrollView {
            summary
                .padding(24)
                .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onAppear {
            boostsLoser = duel.boostedPlayer != nil
        }
        .safeAreaInset(edge: .bottom) {
            actions
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(.black)
        }
        .overlay {
            if duel.champion != nil, !reduceMotion {
                ConfettiView(confetti: Confetti(count: 80, seed: UInt64(duel.wins.values.reduce(0, +))))
            }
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
            Text("번호나 이름을 누르면 바꿀 수 있어요")
                .font(.caption)
                .foregroundStyle(.secondary)
            if let loser = duel.loser {
                Toggle("다음 판에 \(duel.names[loser])에게 점수 \(Duel.boostPercent)% 더 주기", isOn: $boostsLoser)
                    .font(.subheadline)
                    .padding(14)
                    .background(.white.opacity(0.08), in: .rect(cornerRadius: 14))
                    .accessibilityIdentifier("duel-boost")
            }
            if let series = duel.seriesText {
                Text(series)
                    .font(.headline)
                    .monospacedDigit()
                    .accessibilityIdentifier("duel-series")
            }
            if let history {
                Text(history)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("duel-history")
            }
            if duel.canChangeLength {
                Picker("겨루는 길이", selection: Binding { duel.length } set: { onLength($0) }) {
                    ForEach(DuelLength.allCases) { length in
                        Text(length.title).tag(length)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("duel-length")
            }
            Text("먼저 \(duel.length.winsText) 이기면 최종 승리예요. 기록에는 남지 않아요")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func card(for player: Int) -> some View {
        VStack(spacing: 8) {
            TextField(
                DuelNames.number(of: player),
                text: Binding { duel.names.text(for: player) } set: { onName(player, $0) },
                prompt: Text(DuelNames.number(of: player)).foregroundStyle(.white)
            )
            .font(.headline)
            .multilineTextAlignment(.center)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .accessibilityLabel("\(DuelNames.number(of: player)) 이름")
            .accessibilityIdentifier("duel-name-\(player)")
            score(of: player)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(.white.opacity(duel.winner == player ? 0.18 : 0.08), in: .rect(cornerRadius: 14))
        .overlay {
            if duel.winner == player {
                RoundedRectangle(cornerRadius: 14).stroke(.yellow, lineWidth: 2)
                    .allowsHitTesting(false)
            }
        }
    }

    private func score(of player: Int) -> some View {
        VStack(spacing: 8) {
            if let result = duel.result(of: player), let points = duel.points(of: player) {
                Text(points, format: .number)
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
                if player == duel.boostedPlayer {
                    Text("+\(Duel.boostPercent)% 받음")
                        .font(.caption.bold())
                        .foregroundStyle(.yellow)
                }
            } else {
                Text("–")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("duel-player-\(player)")
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button {
                onContinue(boostsLoser)
            } label: {
                Text(duel.champion != nil ? "새로 겨루기" : duel.isFinished ? "한 판 더" : "\(duel.names[duel.player]) 시작").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(.black)
            .accessibilityHint(duel.isFinished ? "이번에는 순서를 바꿔요" : "")
            .accessibilityIdentifier("duel-continue")
            HStack(spacing: 12) {
                Button(action: onSelectSong) {
                    Text("곡 선택").frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("duel-select-song")
                if let shareText = duel.shareText {
                    ShareLink(item: shareText) {
                        Label("공유", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .accessibilityIdentifier("duel-share")
                }
            }
            .buttonStyle(.bordered)
        }
        .controlSize(.large)
    }
}
