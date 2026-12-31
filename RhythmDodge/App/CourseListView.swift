import SwiftUI

struct CourseListView: View {
    let weekly: WeeklyCourse
    let difficulty: Difficulty
    let customSongIDs: [String]
    let customName: String
    let best: (Course) -> Int
    let pinned: Course?
    let weak: Course?
    let timeCourse: (Int) -> Course
    let onMakeCustom: ([String], String) -> Void
    let onChoose: (Course) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    button(for: weekly.course)
                        .accessibilityIdentifier("course-weekly")
                } header: {
                    Text("월요일마다 바뀌어요 · \(weekly.deadlineText)")
                }
                Section {
                    HStack(spacing: 10) {
                        ForEach(TimeCourse.choices, id: \.self) { minutes in
                            Button {
                                onChoose(timeCourse(minutes))
                                dismiss()
                            } label: {
                                Text("\(minutes)분")
                                    .frame(maxWidth: .infinity, minHeight: 32)
                            }
                            .buttonStyle(.bordered)
                            .accessibilityLabel("\(minutes)분 코스")
                            .accessibilityIdentifier("course-minutes-\(minutes)")
                        }
                    }
                } header: {
                    Text("시간에 맞춰 하기")
                }
                if let pinned {
                    Section("목록 맨 위에 고정한 곡") {
                        button(for: pinned)
                            .accessibilityIdentifier("course-pinned")
                    }
                }
                if let weak {
                    Section("\(difficulty.title)에서 정확도가 낮은 세 곡") {
                        button(for: weak)
                            .accessibilityIdentifier("course-weak")
                    }
                }
                Section {
                    ForEach(Course.library) { course in
                        button(for: course)
                            .accessibilityIdentifier("course-\(course.id)")
                    }
                } header: {
                    Text("난이도: \(difficulty.title)")
                }
                Section {
                    let custom = CustomCourse.course(with: customSongIDs, name: customName)
                    if let custom {
                        button(for: custom)
                            .accessibilityIdentifier("course-custom")
                    }
                    NavigationLink {
                        CustomCourseView(songIDs: custom?.songIDs ?? [], name: customName, onSave: onMakeCustom)
                    } label: {
                        Label(custom == nil ? "나만의 코스 만들기" : "곡과 이름 바꾸기", systemImage: "slider.horizontal.3")
                    }
                    .accessibilityIdentifier("make-course")
                } footer: {
                    Text("곡을 쉬지 않고 이어서 해요. 체력도 이어지고, 곡 사이에 \(CourseRun.restHealing)만큼 회복돼요. 시간에 맞춰 하기, 고정한 곡 코스, 약한 곡 코스는 곡이 달라져서 코스 점수는 남지 않고, 곡마다의 기록은 그대로 저장돼요.")
                }
            }
            .navigationTitle("코스")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") {
                        dismiss()
                    }
                    .accessibilityIdentifier("courses-close")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func button(for course: Course) -> some View {
        Button {
            onChoose(course)
            dismiss()
        } label: {
            row(for: course)
        }
        .buttonStyle(.plain)
    }

    private func row(for course: Course) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(course.title)
                        .font(.headline)
                    Text(course.lengthText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(course.songs.map(\.title).joined(separator: " → "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if best(course) > 0 {
                    Text("최고 \(best(course).formatted())")
                        .font(.caption.bold())
                        .monospacedDigit()
                        .foregroundStyle(Color.accentColor)
                }
            }
            Spacer()
            Image(systemName: "play.fill")
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .contentShape(.rect)
    }
}
