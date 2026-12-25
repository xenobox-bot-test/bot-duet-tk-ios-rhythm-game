import SwiftUI

struct StatsView: View {
    let stats: PlayerStats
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

    private var list: some View {
        List {
            Section {
                row("플레이한 판", "\(stats.plays.formatted())판", icon: "play.fill")
                row("플레이한 시간", stats.timeText, icon: "clock.fill")
                row("클리어", "\(stats.clears.formatted())번", icon: "checkmark.seal.fill")
                row(
                    "클리어 비율",
                    stats.clearRate.formatted(.percent.precision(.fractionLength(0))),
                    icon: "percent"
                )
            } footer: {
                Text("도중에 그만둔 판은 세지 않아요. 실패 없이 하기로 한 판은 클리어에 넣지 않아요.")
            }
            Section {
                row("최대 콤보", stats.bestCombo.formatted(), icon: "flame.fill")
                row("Perfect", "\(stats.perfects.formatted())개", icon: "star.fill")
                row("풀콤보", "\(stats.fullCombos.formatted())번", icon: "crown.fill")
                row("아슬아슬하게 피함", "\(stats.closeDodges.formatted())번", icon: "wind")
            }
        }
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
