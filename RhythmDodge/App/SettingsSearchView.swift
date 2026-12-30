import SwiftUI

struct SettingsSearchView: View {
    @Binding var settings: GameSettings
    let onCalibrate: () -> Void
    @State private var text = ""

    var body: some View {
        let topics = SettingsTopic.matching(text)
        List {
            ForEach(SettingsTopic.Place.allCases, id: \.self) { place in
                let found = topics.filter { $0.place == place }
                if !found.isEmpty {
                    Section(place.title) {
                        ForEach(found) { topic in
                            row(for: topic)
                                .accessibilityIdentifier("found-\(topic.rawValue)")
                        }
                    }
                }
            }
        }
        .overlay {
            if topics.isEmpty {
                ContentUnavailableView(
                    "찾는 설정이 없어요",
                    systemImage: "magnifyingglass",
                    description: Text("\"소리\"나 \"색\"처럼 짧게 적어 보세요")
                )
            }
        }
        .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "소리, 색, 이어폰…")
        .navigationTitle("설정 찾기")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func row(for topic: SettingsTopic) -> some View {
        if let toggle = topic.toggle {
            Toggle(topic.title, isOn: $settings[dynamicMember: toggle])
                .disabled(topic == .endsOnMistake && settings.neverFails)
        } else if topic.place == .first {
            choice(for: topic)
        } else {
            NavigationLink(topic.title) {
                page(for: topic.place)
            }
        }
    }

    @ViewBuilder
    private func choice(for topic: SettingsTopic) -> some View {
        if topic == .speed {
            Picker(topic.title, selection: $settings.noteSpeed) {
                ForEach(NoteSpeed.allCases) { speed in
                    Text(speed.title).tag(speed)
                }
            }
        } else {
            Picker(topic.title, selection: $settings.rankTarget) {
                ForEach(RankTarget.allCases) { target in
                    Text(target.title).tag(target)
                }
            }
        }
    }

    @ViewBuilder
    private func page(for place: SettingsTopic.Place) -> some View {
        switch place {
        case .sound: SoundSettingsView(settings: $settings)
        case .display: DisplaySettingsView(settings: $settings)
        case .control: ControlSettingsView(settings: $settings)
        case .timing: TimingSettingsView(settings: $settings, onCalibrate: onCalibrate)
        case .first: EmptyView()
        }
    }
}
