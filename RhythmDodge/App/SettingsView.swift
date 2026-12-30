import SwiftUI

struct SettingsView: View {
    @Binding var settings: GameSettings
    let isReminderDenied: Bool
    let onCalibrate: () -> Void
    let onPractice: (NoteGuide) -> Void
    let onRestore: (Data) -> Void
    @State private var asksToRestore = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("소리와 진동") {
                    Toggle("음악", isOn: $settings.playsMusic)
                        .accessibilityIdentifier("music")
                    Toggle("효과음", isOn: $settings.playsEffects)
                        .accessibilityIdentifier("effects")
                    Toggle("진동", isOn: $settings.usesHaptics)
                        .accessibilityIdentifier("haptics")
                }
                Section {
                    Picker("노트 속도", selection: $settings.noteSpeed) {
                        ForEach(NoteSpeed.allCases) { speed in
                            Text(speed.title).tag(speed)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("note-speed")
                    Toggle("좌우 뒤집기", isOn: $settings.mirrorsLanes)
                        .accessibilityIdentifier("mirror")
                } header: {
                    Text("노트")
                } footer: {
                    Text("속도가 빠를수록 노트 사이가 넓게 보여요. 뒤집으면 왼쪽과 오른쪽이 바뀌어요. 박자와 점수는 그대로예요.")
                }
                Section {
                    Toggle("실패 없이 하기", isOn: $settings.neverFails)
                        .accessibilityIdentifier("never-fails")
                    Toggle("한 번 틀리면 끝", isOn: $settings.endsOnMistake)
                        .disabled(settings.neverFails)
                        .accessibilityIdentifier("ends-on-mistake")
                    if settings.endsOnMistake, !settings.neverFails {
                        Toggle("틀리면 바로 다시 시작", isOn: $settings.retriesAtOnce)
                            .accessibilityIdentifier("retries-at-once")
                    }
                    Toggle("엄격한 판정", isOn: $settings.judgesStrictly)
                        .accessibilityIdentifier("strict")
                    Toggle("노트 숨기기", isOn: $settings.hidesNotes)
                        .accessibilityIdentifier("hides-notes")
                    Toggle("노트 섞기", isOn: $settings.shufflesNotes)
                        .accessibilityIdentifier("shuffle-notes")
                } footer: {
                    Text("실패 없이 하기를 켜면 체력이 0이 되어도 곡이 끝까지 이어지고, 점수와 등급, 연속 기록은 저장되지 않아요. 풀콤보를 노린다면 한 번 틀리면 끝을 켜 보세요. 바로 다시 시작을 함께 켜면 결과 화면 없이 처음부터 이어서 도전해요. 노트가 외워졌다면 노트 섞기를 켜 보세요. 곡 목록의 곡을 할 때마다 노트가 새로 나와요. 노트 숨기기는 노트가 판정선에 닿기 전에 사라져서 박자로만 쳐야 해요. 엄격한 판정은 Perfect와 Good으로 봐 주는 시간을 3분의 2쯤으로 줄여요. 이 넷은 기록이 그대로 저장돼요.")
                }
                Section("자세히 바꾸기") {
                    NavigationLink("소리와 박자") {
                        SoundSettingsView(settings: $settings)
                    }
                    .accessibilityIdentifier("sound-settings")
                    NavigationLink("플레이 화면") {
                        DisplaySettingsView(settings: $settings)
                    }
                    .accessibilityIdentifier("display-settings")
                    NavigationLink("조작") {
                        ControlSettingsView(settings: $settings)
                    }
                    .accessibilityIdentifier("control-settings")
                    NavigationLink {
                        TimingSettingsView(settings: $settings) {
                            onCalibrate()
                            dismiss()
                        }
                    } label: {
                        LabeledContent("타이밍 보정", value: "\(settings.inputOffsetMilliseconds)ms")
                    }
                    .accessibilityIdentifier("timing-settings")
                }
                Section {
                    NavigationLink("한 번에 맞추기") {
                        SettingsPresetView(settings: $settings)
                    }
                    .accessibilityIdentifier("presets")
                } footer: {
                    Text("편하게, 집중해서, 기록 노리기 가운데 고르면 여러 설정이 한꺼번에 바뀌어요.")
                }
                Section {
                    Picker("목표 등급", selection: $settings.rankTarget) {
                        ForEach(RankTarget.allCases) { target in
                            Text(target.title).tag(target)
                        }
                    }
                    .accessibilityIdentifier("rank-target-setting")
                } footer: {
                    Text("목표를 고르면 플레이 중에 몇 번 더 놓쳐도 되는지 보여 줘요. S등급은 장애물에 한 번도 부딪히지 않아야 해요.")
                }
                Section {
                    Toggle("오늘의 도전 알림", isOn: $settings.remindsDaily)
                        .accessibilityIdentifier("reminder")
                    if settings.remindsDaily {
                        Picker("시간", selection: $settings.reminderHour) {
                            ForEach(DailyReminder.hours, id: \.self) { hour in
                                Text("\(hour)시").tag(hour)
                            }
                        }
                        .accessibilityIdentifier("reminder-hour")
                    }
                } footer: {
                    Text(
                        isReminderDenied
                            ? "알림이 꺼져 있어요. 아이폰 설정에서 Rhythm Dodge의 알림을 켜 주세요."
                            : "그날의 도전을 아직 깨지 않았을 때만 알려 줘요."
                    )
                }
                Section {
                    Button("설정을 처음으로 되돌리기", role: .destructive) {
                        asksToRestore = true
                    }
                    .disabled(settings == settings.restored)
                    .accessibilityIdentifier("restore-settings")
                    .confirmationDialog("설정을 처음으로 되돌릴까요?", isPresented: $asksToRestore, titleVisibility: .visible) {
                        Button("되돌리기", role: .destructive) {
                            settings = settings.restored
                        }
                    }
                } footer: {
                    Text("타이밍 보정, 오늘의 도전 알림, 한 주 목표와 기록은 그대로 남아요.")
                }
                Section {
                    NavigationLink("기록 옮기기") {
                        BackupView {
                            onRestore($0)
                            dismiss()
                        }
                    }
                    .accessibilityIdentifier("backup")
                } footer: {
                    Text("휴대폰을 바꿀 때 점수와 업적, 설정을 파일로 옮길 수 있어요.")
                }
            }
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        NoteGuideView(colors: settings.noteColors, shape: settings.noteShape) {
                            onPractice($0)
                            dismiss()
                        }
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .accessibilityLabel("노트와 장애물 알아보기")
                    .accessibilityIdentifier("note-guide")
                }
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        SettingsSearchView(settings: $settings) {
                            onCalibrate()
                            dismiss()
                        }
                    } label: {
                        Image(systemName: "magnifyingglass")
                    }
                    .accessibilityLabel("설정 찾기")
                    .accessibilityIdentifier("find-setting")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") {
                        dismiss()
                    }
                    .accessibilityIdentifier("settings-done")
                }
            }
        }
    }
}
