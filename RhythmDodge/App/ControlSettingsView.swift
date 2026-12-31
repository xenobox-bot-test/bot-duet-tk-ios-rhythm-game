import SwiftUI

struct ControlSettingsView: View {
    @Binding var settings: GameSettings

    var body: some View {
        Form {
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
                Toggle("고른 부분 반복해서 연습", isOn: $settings.repeatsPart)
                    .accessibilityIdentifier("repeats-part")
            } footer: {
                Text("\"이 부분만\" 연습을 하면 결과 화면 없이 바로 다시 시작해요. 실수 없이 세 번 이어서 끝내면 멈추고 결과를 보여 줘요. 그 전에 그만하려면 일시정지를 누르세요.")
            }
            Section {
                Toggle("깨면 다음 곡 이어서 하기", isOn: $settings.playsOn)
                    .accessibilityIdentifier("plays-on")
            } footer: {
                Text("곡을 깨고 결과 화면을 \(GameResult.playOnSeconds)초 동안 건드리지 않으면 다음 곡이 시작돼요. 화면을 누르면 멈춰요.")
            }
            Section {
                Toggle("연습에서 틀리면 되감기", isOn: $settings.rewindsOnMistake)
                    .accessibilityIdentifier("rewinds-on-mistake")
            } footer: {
                Text("구간 연습을 하다 놓치거나 부딪히면 \(Int(PracticePart.rewindSeconds))초 앞으로 돌아가서 바로 다시 해 봐요. 틀린 곳을 넘을 때까지 이어져요.")
            }
        }
        .navigationTitle("조작")
        .navigationBarTitleDisplayMode(.inline)
    }
}
