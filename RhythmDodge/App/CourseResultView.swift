import SwiftUI

struct CourseResultView: View {
    let run: CourseRun
    let onRetry: () -> Void
    let onPractice: (Song) -> Void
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
            Image(systemName: run.isCleared ? "flag.checkered" : "flag.slash.fill")
                .font(.system(size: 56))
                .foregroundStyle(run.isCleared ? Color.accentColor : .red)
            Text(run.isCleared ? "코스 완주!" : "코스 실패")
                .font(.largeTitle.bold())
                .accessibilityIdentifier("course-outcome")
            Text("\(run.course.title) · \(run.difficulty.title)")
                .foregroundStyle(.secondary)
            Text(run.total, format: .number)
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .monospacedDigit()
                .accessibilityIdentifier("course-total")
            Text(run.recordText)
                .font(.headline)
                .foregroundStyle(run.isNewRecord ? Color.accentColor : .secondary)
            if let level = run.newLevel {
                Label("레벨 업! \(level.text)", systemImage: "arrow.up.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.accentColor)
                    .accessibilityIdentifier("level-up")
            }
            if let reward = run.rewardText {
                Label(reward, systemImage: "sparkles")
                    .font(.subheadline.bold())
                    .foregroundStyle(.yellow)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityIdentifier("course-reward")
            }
            VStack(spacing: 10) {
                ForEach(Array(run.course.songs.enumerated()), id: \.offset) { index, song in
                    HStack {
                        Text(song.title)
                        Spacer()
                        if run.results.indices.contains(index) {
                            Text(run.results[index].board.score, format: .number)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                            Text(run.results[index].rank.rawValue)
                                .font(.system(.title3, design: .rounded, weight: .black))
                                .frame(minWidth: 26)
                        } else {
                            Text("–")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(16)
            .background(.white.opacity(0.08), in: .rect(cornerRadius: 14))
            if let song = run.weakestSong {
                Button {
                    onPractice(song)
                } label: {
                    Label("\(song.title)만 다시 해 보기", systemImage: "scope")
                        .font(.subheadline.bold())
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .accessibilityIdentifier("course-weakest")
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            ShareLink(item: run.shareText) {
                Label("결과 공유", systemImage: "square.and.arrow.up")
                    .font(.subheadline.bold())
            }
            .accessibilityIdentifier("course-share")
            Button(action: onRetry) {
                Text("코스 다시 하기").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(.black)
            .accessibilityIdentifier("course-retry")
            Button(action: onSelectSong) {
                Text("곡 선택").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .controlSize(.large)
    }
}
