import SwiftUI

struct WordSongView: View {
    let recent: [String]
    let difficulty: Difficulty
    let best: (Song) -> Int
    let onStart: (Song, FriendTarget?) -> Void
    let onDuel: (Song) -> Void
    @State private var word = ""
    @State private var friendScore = ""
    @FocusState private var isTyping: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let song = WordSong.song(for: word)
        NavigationStack {
            Form {
                Section {
                    TextField("이름이나 단어", text: $word)
                        .focused($isTyping)
                        .submitLabel(.done)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("word")
                } footer: {
                    Text("같은 말을 넣으면 누구나 같은 곡이 나와요. 친구와 점수를 겨뤄 보세요. \(WordSong.longestWord)글자까지 써요.")
                }
                if let song {
                    Section {
                        HStack(spacing: 12) {
                            Capsule()
                                .fill(Color(hue: song.hue, saturation: 0.78, brightness: 0.95))
                                .frame(width: 4, height: 34)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(song.title)
                                    .font(.headline)
                                Text(WordSong.summary(of: song))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if best(song) > 0 {
                                Text("최고 \(best(song).formatted())")
                                    .font(.subheadline.bold())
                                    .monospacedDigit()
                            }
                        }
                        TextField("친구 점수 (없어도 돼요)", text: $friendScore)
                            .keyboardType(.numberPad)
                            .accessibilityIdentifier("friend-score")
                        Button("\(difficulty.title) 난이도로 시작") {
                            onStart(song, FriendTarget(text: friendScore))
                            dismiss()
                        }
                        .font(.headline)
                        .accessibilityIdentifier("word-start")
                        Button {
                            onDuel(song)
                            dismiss()
                        } label: {
                            Label("이 곡으로 둘이서 겨루기", systemImage: "person.2.fill")
                        }
                        .accessibilityIdentifier("word-duel")
                    } footer: {
                        Text("친구 점수를 넣으면 플레이하는 동안 얼마나 남았는지 보여 줘요. 난이도도 친구와 똑같이 맞추세요.")
                    }
                }
                let others = recent.filter { $0 != word }
                if !others.isEmpty {
                    Section("최근에 한 곡") {
                        ForEach(others, id: \.self) { other in
                            Button(other) {
                                word = other
                                isTyping = false
                            }
                            .foregroundStyle(.white)
                        }
                    }
                }
            }
            .navigationTitle("이름으로 만드는 곡")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") {
                        dismiss()
                    }
                    .accessibilityIdentifier("word-close")
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear {
            word = recent.first ?? ""
            isTyping = word.isEmpty
        }
    }
}
