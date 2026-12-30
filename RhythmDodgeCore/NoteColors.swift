enum NoteColors: String, CaseIterable, Codable, Identifiable, Sendable {
    struct Tone: Equatable, Sendable {
        let red: Double
        let green: Double
        let blue: Double

        func distance(to other: Tone) -> Double {
            abs(red - other.red) + abs(green - other.green) + abs(blue - other.blue)
        }
    }

    case standard
    case blueOrange
    case violetYellow

    var id: Self { self }

    var title: String {
        switch self {
        case .standard: "기본"
        case .blueOrange: "파랑·주황"
        case .violetYellow: "보라·노랑"
        }
    }

    var beat: Tone {
        switch self {
        case .standard: Tone(red: 0.20, green: 0.90, blue: 0.95)
        case .blueOrange: Tone(red: 0.30, green: 0.60, blue: 1.00)
        case .violetYellow: Tone(red: 0.72, green: 0.48, blue: 1.00)
        }
    }

    var obstacle: Tone {
        switch self {
        case .standard: Tone(red: 1.00, green: 0.25, blue: 0.35)
        case .blueOrange: Tone(red: 1.00, green: 0.55, blue: 0.10)
        case .violetYellow: Tone(red: 1.00, green: 0.86, blue: 0.15)
        }
    }

    var offbeat: Tone {
        switch self {
        case .standard: Tone(red: 0.55, green: 0.55, blue: 1.00)
        case .blueOrange: Tone(red: 0.10, green: 0.90, blue: 0.70)
        case .violetYellow: Tone(red: 0.20, green: 0.60, blue: 1.00)
        }
    }

    var heart: Tone {
        Tone(red: 1.00, green: 0.60, blue: 0.80)
    }

    var bolt: Tone {
        Tone(red: 0.55, green: 1.00, blue: 0.35)
    }

    func tone(for kind: Note.Kind) -> Tone {
        switch kind {
        case .beat: beat
        case .obstacle: obstacle
        case .shield: shield
        case .heart: heart
        case .bolt: bolt
        }
    }

    var shield: Tone {
        switch self {
        case .standard: Tone(red: 1.00, green: 0.82, blue: 0.20)
        case .blueOrange: Tone(red: 0.95, green: 0.95, blue: 1.00)
        case .violetYellow: Tone(red: 0.40, green: 1.00, blue: 0.80)
        }
    }
}
