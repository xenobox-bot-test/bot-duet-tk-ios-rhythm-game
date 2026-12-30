import SwiftUI

struct SettingsView: View {
    @Binding var settings: GameSettings
    let isReminderDenied: Bool
    let onCalibrate: () -> Void
    let onPractice: (NoteGuide) -> Void
    let onRestore: (Data) -> Void
    @State private var asksToRestore = false
    @Environment(\.dismiss) private var dismiss

    private var offset: Binding<Double> {
        Binding(
            get: { Double(settings.inputOffsetMilliseconds) },
            set: { settings.setInputOffset(milliseconds: Int($0)) }
        )
    }

    private var music: Binding<Double> {
        Binding(get: { Double(settings.musicPercent) }, set: { settings.setMusic(percent: Int($0)) })
    }

    private var effects: Binding<Double> {
        Binding(get: { Double(settings.effectsPercent) }, set: { settings.setEffects(percent: Int($0)) })
    }

    private func sample(_ title: String, icon: String, tone: NoteColors.Tone) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: icon)
                .foregroundStyle(tone.color)
        }
    }

    private func volumeRow(_ title: String, percent: Int, value: Binding<Double>, isOn: Bool) -> some View {
        HStack(spacing: 14) {
            Text(title)
                .frame(width: 56, alignment: .leading)
            Slider(
                value: value,
                in: Double(GameSettings.volumeRange.lowerBound)...Double(GameSettings.volumeRange.upperBound),
                step: Double(GameSettings.volumeStep)
            )
            .accessibilityLabel("\(title) 크기")
            Text("\(percent)%")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 48, alignment: .trailing)
                .accessibilityHidden(true)
        }
        .disabled(!isOn)
    }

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
                    Picker("치는 소리", selection: $settings.hitSound) {
                        ForEach(HitSound.allCases) { sound in
                            Text(sound.title).tag(sound)
                        }
                    }
                    .pickerStyle(.segmented)
                    .disabled(!settings.playsEffects)
                    .accessibilityIdentifier("hit-sound")
                } header: {
                    Text("치는 소리")
                } footer: {
                    Text("고르면 한 번 들려줘요. 멜로디는 레인마다 곡에 맞는 다른 음이 나요. 다음 판부터 바뀌어요.")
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
                    volumeRow("음악", percent: settings.musicPercent, value: music, isOn: settings.playsMusic)
                    volumeRow("효과음", percent: settings.effectsPercent, value: effects, isOn: settings.playsEffects)
                } header: {
                    Text("소리 크기")
                } footer: {
                    Text("음악이 치는 소리를 가리면 음악을 조금 줄여 보세요.")
                }
                Section {
                    Picker("멜로디 악기", selection: $settings.melody) {
                        Text("곡마다 다르게").tag(Instrument?.none)
                        ForEach(Instrument.allCases) { instrument in
                            Text(instrument.title).tag(Instrument?.some(instrument))
                        }
                    }
                    .disabled(!settings.playsMusic)
                    .accessibilityIdentifier("melody")
                } footer: {
                    Text("모든 곡의 멜로디를 고른 악기로 바꿔요. 고르면 지금 고른 곡으로 들려줘요.")
                }
                Section {
                    Toggle("박자마다 진동", isOn: $settings.vibratesOnBeats)
                        .disabled(!settings.usesHaptics)
                        .accessibilityIdentifier("beat-haptics")
                    Toggle("박자마다 똑딱 소리", isOn: $settings.ticksOnBeats)
                        .disabled(!settings.playsEffects)
                        .accessibilityIdentifier("beat-ticks")
                } footer: {
                    Text("소리를 끄고 할 때는 손으로 박자를 느낄 수 있고, 박자를 놓칠 때는 똑딱 소리를 따라 칠 수 있어요. 진동이나 효과음이 켜져 있어야 해요.")
                }
                Section {
                    Toggle("장애물을 소리로 알리기", isOn: $settings.warnsBySound)
                        .disabled(!settings.playsEffects)
                        .accessibilityIdentifier("sound-warning")
                } footer: {
                    Text("지금 있는 레인으로 장애물이 오면 부딪히기 조금 전에 짧은 소리가 나요. 효과음이 켜져 있어야 해요.")
                }
                Section {
                    Toggle("밀어서 피하기", isOn: $settings.slidesToDodge)
                        .accessibilityIdentifier("slides-to-dodge")
                } footer: {
                    Text("누른 손가락을 떼지 않고 옆 레인으로 밀면 플레이어가 따라 움직여요. 노트는 그대로 눌러서 쳐요. 길게 누르는 노트를 누르는 동안에는 밀어도 그 자리에 있어요.")
                }
                Section {
                    Toggle("피버 모아 두기", isOn: $settings.savesFever)
                        .accessibilityIdentifier("saves-fever")
                } footer: {
                    Text("번개 게이지가 다 차도 바로 시작하지 않아요. 누른 손가락을 위로 밀면 피버가 시작돼요. 진행 바의 번개 표시가 노트가 가장 몰린 곳이에요. 그 전에 놓치면 게이지가 줄어요. 오늘의 도전과 둘이서 겨루기에서는 평소처럼 바로 시작해요.")
                }
                Section {
                    Toggle("움직임 줄이기", isOn: $settings.calmsMotion)
                        .accessibilityIdentifier("calms-motion")
                } footer: {
                    Text("배경의 움직임, 퍼지는 효과, 깜빡임, 색종이를 줄여요. 어지럽거나 눈이 피로할 때 켜 보세요. 옆에서 미끄러져 오는 장애물은 처음부터 제자리에 나와요. 판정은 그대로예요.")
                }
                Section {
                    Toggle("타이밍 막대", isOn: $settings.showsTimingBar)
                        .accessibilityIdentifier("timing-bar")
                    Toggle("시작할 때 박자 세기", isOn: $settings.countsIn)
                        .accessibilityIdentifier("counts-in")
                    Toggle("박자 선", isOn: $settings.showsBeatLines)
                        .accessibilityIdentifier("beat-lines")
                    Toggle("타이밍 고리", isOn: $settings.showsTimingRing)
                        .accessibilityIdentifier("timing-ring")
                    Toggle("점수 숨기기", isOn: $settings.hidesScore)
                        .accessibilityIdentifier("hides-score")
                    Toggle("콤보를 크게 보기", isOn: $settings.showsBigCombo)
                        .disabled(settings.hidesScore)
                        .accessibilityIdentifier("big-combo")
                    Picker("배경", selection: $settings.backdrop) {
                        ForEach(Backdrop.allCases) { backdrop in
                            Text(backdrop.title).tag(backdrop)
                        }
                    }
                    .accessibilityIdentifier("backdrop")
                    Picker("배경 밝기", selection: $settings.backdropLight) {
                        ForEach(BackdropLight.allCases) { light in
                            Text(light.title).tag(light)
                        }
                    }
                    .accessibilityIdentifier("backdrop-light")
                    Picker("노트 색", selection: $settings.noteColors) {
                        ForEach(NoteColors.allCases) { colors in
                            Text(colors.title).tag(colors)
                        }
                    }
                    .accessibilityIdentifier("note-colors")
                    HStack(spacing: 16) {
                        sample("노트", icon: "circle.fill", tone: settings.noteColors.beat)
                        if settings.tintsOffbeats {
                            sample("엇박자", icon: "circle.fill", tone: settings.noteColors.offbeat)
                        }
                        sample("장애물", icon: "xmark.square.fill", tone: settings.noteColors.obstacle)
                        sample("보호막", icon: "shield.fill", tone: settings.noteColors.shield)
                    }
                    .font(.caption)
                    .accessibilityHidden(true)
                    Toggle("엇박자 노트 색 다르게", isOn: $settings.tintsOffbeats)
                        .accessibilityIdentifier("offbeat-colors")
                    Picker("노트 크기", selection: $settings.noteSize) {
                        ForEach(NoteSize.allCases) { size in
                            Text(size.title).tag(size)
                        }
                    }
                    .accessibilityIdentifier("note-size")
                    Picker("노트 모양", selection: $settings.noteShape) {
                        ForEach(NoteShape.allCases) { shape in
                            Text(shape.title).tag(shape)
                        }
                    }
                    .accessibilityIdentifier("note-shape")
                    Picker("치는 효과", selection: $settings.hitEffect) {
                        ForEach(HitEffect.allCases) { effect in
                            Text(effect.title).tag(effect)
                        }
                    }
                    .accessibilityIdentifier("hit-effect")
                    Picker("움직일 때 흔적", selection: $settings.moveTrail) {
                        ForEach(MoveTrail.allCases) { trail in
                            Text(trail.title).tag(trail)
                        }
                    }
                    .accessibilityIdentifier("move-trail")
                    Picker("판정 글자", selection: $settings.judgementText) {
                        ForEach(JudgementText.allCases) { text in
                            Text(text.title).tag(text)
                        }
                    }
                    .accessibilityIdentifier("judgement-text")
                    Picker("판정선 높이", selection: $settings.hitLine) {
                        ForEach(HitLineHeight.allCases) { height in
                            Text(height.title).tag(height)
                        }
                    }
                    .accessibilityIdentifier("hit-line")
                    Picker("레인 위치", selection: $settings.playSide) {
                        ForEach(PlaySide.allCases) { side in
                            Text(side.title).tag(side)
                        }
                    }
                    .accessibilityIdentifier("play-side")
                } header: {
                    Text("플레이 화면")
                } footer: {
                    Text("타이밍 막대는 화면 아래에서 방금 친 노트가 빨랐는지(왼쪽) 느렸는지(오른쪽) 보여 줘요. 박자 선은 음악의 박자에 맞춰 내려오고, 마디가 시작하는 선은 더 밝아요. 타이밍 고리는 다음에 칠 레인에서 점점 줄어들고, 가장 작아지는 순간이 칠 때예요. 점수 숨기기를 켜면 플레이 중에 점수, 등급, 콤보가 안 보여서 노트에만 집중할 수 있고, 결과에는 그대로 나와요. 치는 효과는 노트를 칠 때 퍼지는 모양이에요. PERFECT 글자가 노트를 가리면 판정 글자를 줄여 보세요. 손가락이 노트를 가리면 판정선을 높여 보세요. 한 손으로 할 때는 레인 위치를 엄지 쪽으로 모아 보세요. 빨강과 초록이 비슷해 보이면 파랑·주황을 골라 보세요. 여기서 무엇을 바꿔도 판정은 그대로예요.")
                }
                Section {
                    LabeledContent("보정") {
                        Text("\(settings.inputOffsetMilliseconds)ms")
                            .monospacedDigit()
                            .accessibilityIdentifier("offset-value")
                    }
                    Slider(
                        value: offset,
                        in: Double(GameSettings.offsetRange.lowerBound)...Double(GameSettings.offsetRange.upperBound),
                        step: Double(GameSettings.offsetStep)
                    )
                    .accessibilityLabel("타이밍 보정")
                    .accessibilityIdentifier("offset")
                    Button("박자에 맞춰 탭해서 재기") {
                        onCalibrate()
                        dismiss()
                    }
                    .accessibilityIdentifier("calibrate")
                    Button("0으로 되돌리기") {
                        settings.setInputOffset(milliseconds: 0)
                    }
                    .disabled(settings.inputOffsetMilliseconds == 0)
                } header: {
                    Text("타이밍 보정 · \(settings.audioOutput.title)")
                } footer: {
                    Text("느림이 자주 나오면 값을 올리고, 빠름이 자주 나오면 내리세요. 무선 이어폰은 소리가 늦게 나와서 값을 따로 기억해요. 연결하면 알아서 바뀌고, 처음 연결했을 때 한 번 재 두면 좋아요.")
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
