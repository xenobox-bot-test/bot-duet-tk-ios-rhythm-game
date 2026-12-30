import SwiftUI

struct DisplaySettingsView: View {
    @Binding var settings: GameSettings

    var body: some View {
        Form {
            Section {
                Toggle("타이밍 막대", isOn: $settings.showsTimingBar)
                    .accessibilityIdentifier("timing-bar")
                Toggle("시작할 때 박자 세기", isOn: $settings.countsIn)
                    .accessibilityIdentifier("counts-in")
                Toggle("박자 선", isOn: $settings.showsBeatLines)
                    .accessibilityIdentifier("beat-lines")
                Toggle("타이밍 고리", isOn: $settings.showsTimingRing)
                    .accessibilityIdentifier("timing-ring")
                Toggle("최고 기록 그림자", isOn: $settings.showsGhost)
                    .accessibilityIdentifier("ghost")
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
                Text("타이밍 막대는 화면 아래에서 방금 친 노트가 빨랐는지(왼쪽) 느렸는지(오른쪽) 보여 줘요. 박자 선은 음악의 박자에 맞춰 내려오고, 마디가 시작하는 선은 더 밝아요. 타이밍 고리는 다음에 칠 레인에서 점점 줄어들고, 가장 작아지는 순간이 칠 때예요. 최고 기록 그림자는 최고 점수를 낸 판에서 내가 어느 레인에 있었는지 보여 줘요. 점수 숨기기를 켜면 플레이 중에 점수, 등급, 콤보가 안 보여서 노트에만 집중할 수 있고, 결과에는 그대로 나와요. 치는 효과는 노트를 칠 때 퍼지는 모양이에요. PERFECT 글자가 노트를 가리면 판정 글자를 줄여 보세요. 손가락이 노트를 가리면 판정선을 높여 보세요. 한 손으로 할 때는 레인 위치를 엄지 쪽으로 모아 보세요. 빨강과 초록이 비슷해 보이면 파랑·주황을 골라 보세요. 여기서 무엇을 바꿔도 판정은 그대로예요.")
            }
            Section {
                Toggle("움직임 줄이기", isOn: $settings.calmsMotion)
                    .accessibilityIdentifier("calms-motion")
            } footer: {
                Text("배경의 움직임, 퍼지는 효과, 깜빡임, 색종이를 줄여요. 어지럽거나 눈이 피로할 때 켜 보세요. 옆에서 미끄러져 오는 장애물은 처음부터 제자리에 나와요. 판정은 그대로예요.")
            }
        }
        .navigationTitle("플레이 화면")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sample(_ title: String, icon: String, tone: NoteColors.Tone) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: icon)
                .foregroundStyle(tone.color)
        }
    }
}
