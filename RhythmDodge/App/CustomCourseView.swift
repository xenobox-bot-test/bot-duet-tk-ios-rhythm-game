import SwiftUI

struct CustomCourseView: View {
    @State private var songIDs: [String]
    @State private var name: String
    private let onSave: ([String], String) -> Void
    @Environment(\.dismiss) private var dismiss

    init(songIDs: [String], name: String, onSave: @escaping ([String], String) -> Void) {
        _songIDs = State(initialValue: songIDs)
        _name = State(initialValue: name)
        self.onSave = onSave
    }

    var body: some View {
        List {
            Section {
                TextField(CustomCourse.defaultTitle, text: $name)
                    .submitLabel(.done)
                    .accessibilityLabel("코스 이름")
                    .accessibilityIdentifier("custom-name")
            } header: {
                Text("이름")
            }
            Section {
                ForEach(Song.library) { song in
                    row(for: song)
                }
            } header: {
                Text(CustomCourse.guideText(for: songIDs))
                    .accessibilityIdentifier("custom-guide")
            } footer: {
                Text("고른 순서대로 이어서 해요. 최고 점수는 곡과 순서마다 따로 남아요.")
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .navigationTitle("나만의 코스")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("저장") {
                    onSave(songIDs, name)
                    dismiss()
                }
                .disabled(CustomCourse.course(with: songIDs) == nil)
                .accessibilityIdentifier("custom-save")
            }
        }
    }

    private func row(for song: Song) -> some View {
        let position = songIDs.firstIndex(of: song.id).map { $0 + 1 }
        return Button {
            songIDs = CustomCourse.toggling(song.id, in: songIDs)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: position.map { "\($0).circle.fill" } ?? "circle")
                    .font(.title3)
                    .foregroundStyle(position == nil ? Color.secondary : Color.accentColor)
                Text(song.title)
                Spacer()
                Text("\(song.tempoText) · \(song.lengthText)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(position.map { "\($0)번째, \(song.title)" } ?? song.title)
        .accessibilityAddTraits(position == nil ? [] : .isSelected)
        .accessibilityIdentifier("custom-\(song.id)")
    }
}
