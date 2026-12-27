import Foundation

enum NoteSpeed: Double, CaseIterable, Codable, Identifiable, Sendable {
    case slow = 0.8
    case normal = 1
    case fast = 1.25
    case fastest = 1.5

    var id: Self { self }

    var title: String {
        "\(rawValue.formatted())×"
    }
}

struct GameSettings: Codable, Equatable, Sendable {
    static let offsetRange = -200...200
    static let offsetStep = 5

    var playsMusic = true
    var playsEffects = true
    var usesHaptics = true
    var hitSound = HitSound.bell
    var noteSpeed = NoteSpeed.normal
    var showsTimingBar = true
    var backdrop = Backdrop.stars
    var mirrorsLanes = false
    var neverFails = false
    var remindsDaily = false
    var reminderHour = 20
    private(set) var inputOffsetMilliseconds = 0

    var inputOffset: TimeInterval {
        Double(inputOffsetMilliseconds) / 1000
    }

    mutating func setInputOffset(milliseconds: Int) {
        let stepped = Int((Double(milliseconds) / Double(Self.offsetStep)).rounded()) * Self.offsetStep
        inputOffsetMilliseconds = min(max(stepped, Self.offsetRange.lowerBound), Self.offsetRange.upperBound)
    }

    func suggestedOffset(for board: ScoreBoard) -> Int? {
        guard board.hitCount >= 10, let average = board.averageOffset, abs(average) >= 0.015 else {
            return nil
        }
        var adjusted = self
        adjusted.setInputOffset(milliseconds: inputOffsetMilliseconds + Int((average * 1000).rounded()))
        return adjusted == self ? nil : adjusted.inputOffsetMilliseconds
    }
}

extension GameSettings {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        playsMusic = try values.decodeIfPresent(Bool.self, forKey: .playsMusic) ?? playsMusic
        playsEffects = try values.decodeIfPresent(Bool.self, forKey: .playsEffects) ?? playsEffects
        usesHaptics = try values.decodeIfPresent(Bool.self, forKey: .usesHaptics) ?? usesHaptics
        hitSound = (try? values.decodeIfPresent(HitSound.self, forKey: .hitSound)) ?? hitSound
        noteSpeed = (try? values.decodeIfPresent(NoteSpeed.self, forKey: .noteSpeed)) ?? noteSpeed
        showsTimingBar = try values.decodeIfPresent(Bool.self, forKey: .showsTimingBar) ?? showsTimingBar
        backdrop = (try? values.decodeIfPresent(Backdrop.self, forKey: .backdrop)) ?? backdrop
        mirrorsLanes = try values.decodeIfPresent(Bool.self, forKey: .mirrorsLanes) ?? mirrorsLanes
        neverFails = try values.decodeIfPresent(Bool.self, forKey: .neverFails) ?? neverFails
        remindsDaily = try values.decodeIfPresent(Bool.self, forKey: .remindsDaily) ?? remindsDaily
        reminderHour = try values.decodeIfPresent(Int.self, forKey: .reminderHour) ?? reminderHour
        setInputOffset(milliseconds: try values.decodeIfPresent(Int.self, forKey: .inputOffsetMilliseconds) ?? 0)
    }
}

struct SettingsStore {
    private static let key = "settings"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> GameSettings {
        guard let data = defaults.data(forKey: Self.key),
              let settings = try? JSONDecoder().decode(GameSettings.self, from: data) else {
            return GameSettings()
        }
        return settings
    }

    func save(_ settings: GameSettings) {
        defaults.set(try? JSONEncoder().encode(settings), forKey: Self.key)
    }
}
