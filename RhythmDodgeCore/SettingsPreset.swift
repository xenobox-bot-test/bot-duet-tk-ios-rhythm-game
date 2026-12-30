enum SettingsPreset: String, CaseIterable, Identifiable, Sendable {
    case easygoing
    case focused
    case expert

    var id: Self { self }

    var title: String {
        switch self {
        case .easygoing: "편하게"
        case .focused: "집중해서"
        case .expert: "기록 노리기"
        }
    }

    var detail: String {
        switch self {
        case .easygoing: "노트가 천천히 내려오고 크게 보여요. 박자를 세어 주고, 똑딱 소리와 장애물 소리가 도와줘요."
        case .focused: "점수와 판정 글자를 숨기고 배경을 비워서 노트만 보여요."
        case .expert: "노트가 빨라지고 S등급까지 몇 번 더 놓쳐도 되는지 보여요. 콤보는 노트 뒤에 크게 나와요."
        }
    }

    var icon: String {
        switch self {
        case .easygoing: "leaf.fill"
        case .focused: "scope"
        case .expert: "flame.fill"
        }
    }

    func applied(to settings: GameSettings) -> GameSettings {
        var changed = settings
        let isEasy = self == .easygoing
        let isFocused = self == .focused
        let isExpert = self == .expert
        changed.noteSpeed = isEasy ? .slow : isExpert ? .fast : .normal
        changed.noteSize = isEasy ? .large : .normal
        changed.countsIn = isEasy || settings.countsIn
        changed.ticksOnBeats = isEasy
        changed.warnsBySound = isEasy
        changed.hidesScore = isFocused
        changed.showsBigCombo = isExpert
        changed.showsTimingBar = !isFocused
        changed.showsBeatLines = !isFocused
        changed.judgementText = isFocused ? .off : isExpert ? .notPerfect : .all
        changed.backdrop = isFocused ? .plain : .automatic
        changed.backdropLight = isFocused ? .dark : isExpert ? .soft : .normal
        changed.rankTarget = isExpert ? .s : .off
        return changed
    }

    static func current(in settings: GameSettings) -> SettingsPreset? {
        allCases.first { $0.applied(to: settings) == settings }
    }
}
