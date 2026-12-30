struct GameRules: Codable, Equatable, Sendable {
    var obstacleDamage = 20
    var feverGain = 1
    var hidesNotes = false
    var startingHealth = ScoreBoard.maximumHealth
    var endsOnMistake = false
    var isStrict = false
    var savesFever = false

    var isPlayable: Bool {
        (0...ScoreBoard.maximumHealth).contains(obstacleDamage)
            && (0...10).contains(feverGain)
            && (1...ScoreBoard.maximumHealth).contains(startingHealth)
    }

    var window: JudgementWindow {
        isStrict ? .strict : .standard
    }

    func noteOpacity(at progress: Double) -> Double {
        guard hidesNotes else {
            return 1
        }
        return min(max((0.7 - progress) / 0.25, 0), 1)
    }
}

enum DailyRule: String, CaseIterable, Sendable {
    case plain
    case hidden
    case spikes
    case rush

    var title: String? {
        switch self {
        case .plain: nil
        case .hidden: "숨는 노트"
        case .spikes: "아픈 장애물"
        case .rush: "빠른 피버"
        }
    }

    var detail: String? {
        switch self {
        case .plain: nil
        case .hidden: "노트가 내려오다 사라져요"
        case .spikes: "장애물에 두 배로 아파요"
        case .rush: "피버가 두 배 빨리 차요"
        }
    }

    var icon: String {
        switch self {
        case .plain: "music.note"
        case .hidden: "eye.slash.fill"
        case .spikes: "exclamationmark.triangle.fill"
        case .rush: "bolt.fill"
        }
    }

    var rules: GameRules {
        switch self {
        case .plain: GameRules()
        case .hidden: GameRules(hidesNotes: true)
        case .spikes: GameRules(obstacleDamage: 40)
        case .rush: GameRules(feverGain: 2)
        }
    }
}
