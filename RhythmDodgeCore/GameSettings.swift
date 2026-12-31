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

    var next: NoteSpeed? {
        Self.allCases.first { $0.rawValue > rawValue }
    }
}

struct GameSettings: Codable, Equatable, Sendable {
    static let offsetRange = -200...200
    static let offsetStep = 5
    static let volumeRange = 10...100
    static let volumeStep = 10
    static let sidePan: Float = 0.8

    var playsMusic = true
    var playsEffects = true
    var usesHaptics = true
    var vibratesOnBeats = false
    var ticksOnBeats = false
    var warnsBySound = false
    var pansByLane = false
    var hitSound = HitSound.bell
    var melody: Instrument?
    var noteSpeed = NoteSpeed.normal
    var showsTimingBar = true
    var showsBeatLines = true
    var showsFireworks = true
    var showsTimingRing = false
    var showsGhost = false
    var tintsOffbeats = false
    var countsIn = true
    var slidesToDodge = false
    var savesFever = false
    var calmsMotion = false
    var hidesScore = false
    var showsBigCombo = false
    var rankTarget = RankTarget.off
    var backdrop = Backdrop.automatic
    var backdropLight = BackdropLight.normal
    var noteSize = NoteSize.normal
    var noteShape = NoteShape.circle
    var playerSize = PlayerSize.normal
    var hitEffect = HitEffect.ring
    var moveTrail = MoveTrail.shadow
    var judgementText = JudgementText.all
    var hitLine = HitLineHeight.normal
    var playSide = PlaySide.full
    var noteColors = NoteColors.standard
    var mirrorsLanes = false
    var shufflesNotes = false
    var neverFails = false
    var endsOnMistake = false
    var retriesAtOnce = false
    var repeatsPart = false
    var rewindsOnMistake = false
    var playsOn = false
    var judgesStrictly = false
    var hidesNotes = false
    var remindsDaily = false
    var reminderHour = 20
    var weeklyGoal = WeeklyGoal.off
    var chosenTitle: String?
    private(set) var inputOffsetMilliseconds = 0
    private(set) var audioOutput = AudioOutput.phone
    private var savedOffsets: [String: Int] = [:]
    private(set) var musicPercent = 100
    private(set) var effectsPercent = 100

    var inputOffset: TimeInterval {
        Double(inputOffsetMilliseconds) / 1000
    }

    var musicVolume: Float {
        playsMusic ? Float(musicPercent) / 100 : 0
    }

    var effectsVolume: Float {
        playsEffects ? Float(effectsPercent) / 100 : 0
    }

    func pan(for lane: Lane) -> Float {
        guard pansByLane else {
            return 0
        }
        return switch lane {
        case .left: -Self.sidePan
        case .center: 0
        case .right: Self.sidePan
        }
    }

    mutating func setMusic(percent: Int) {
        musicPercent = Self.volume(percent)
    }

    mutating func setEffects(percent: Int) {
        effectsPercent = Self.volume(percent)
    }

    private static func volume(_ percent: Int) -> Int {
        let stepped = Int((Double(percent) / Double(volumeStep)).rounded()) * volumeStep
        return min(max(stepped, volumeRange.lowerBound), volumeRange.upperBound)
    }

    mutating func setInputOffset(milliseconds: Int) {
        let stepped = Int((Double(milliseconds) / Double(Self.offsetStep)).rounded()) * Self.offsetStep
        inputOffsetMilliseconds = min(max(stepped, Self.offsetRange.lowerBound), Self.offsetRange.upperBound)
    }

    mutating func use(_ output: AudioOutput) {
        guard output != audioOutput else {
            return
        }
        savedOffsets[audioOutput.rawValue] = inputOffsetMilliseconds
        audioOutput = output
        setInputOffset(milliseconds: savedOffsets[output.rawValue] ?? inputOffsetMilliseconds)
    }

    var restored: GameSettings {
        applying(GameSettings())
    }

    func applying(_ other: GameSettings) -> GameSettings {
        var changed = other
        changed.audioOutput = audioOutput
        changed.savedOffsets = savedOffsets
        changed.setInputOffset(milliseconds: inputOffsetMilliseconds)
        changed.remindsDaily = remindsDaily
        changed.reminderHour = reminderHour
        changed.weeklyGoal = weeklyGoal
        changed.chosenTitle = chosenTitle
        return changed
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
        vibratesOnBeats = try values.decodeIfPresent(Bool.self, forKey: .vibratesOnBeats) ?? vibratesOnBeats
        ticksOnBeats = try values.decodeIfPresent(Bool.self, forKey: .ticksOnBeats) ?? ticksOnBeats
        warnsBySound = try values.decodeIfPresent(Bool.self, forKey: .warnsBySound) ?? warnsBySound
        pansByLane = try values.decodeIfPresent(Bool.self, forKey: .pansByLane) ?? pansByLane
        hitSound = (try? values.decodeIfPresent(HitSound.self, forKey: .hitSound)) ?? hitSound
        noteSpeed = (try? values.decodeIfPresent(NoteSpeed.self, forKey: .noteSpeed)) ?? noteSpeed
        showsTimingBar = try values.decodeIfPresent(Bool.self, forKey: .showsTimingBar) ?? showsTimingBar
        showsBeatLines = try values.decodeIfPresent(Bool.self, forKey: .showsBeatLines) ?? showsBeatLines
        showsFireworks = try values.decodeIfPresent(Bool.self, forKey: .showsFireworks) ?? showsFireworks
        countsIn = try values.decodeIfPresent(Bool.self, forKey: .countsIn) ?? countsIn
        savesFever = try values.decodeIfPresent(Bool.self, forKey: .savesFever) ?? savesFever
        slidesToDodge = try values.decodeIfPresent(Bool.self, forKey: .slidesToDodge) ?? slidesToDodge
        calmsMotion = try values.decodeIfPresent(Bool.self, forKey: .calmsMotion) ?? calmsMotion
        hidesScore = try values.decodeIfPresent(Bool.self, forKey: .hidesScore) ?? hidesScore
        showsBigCombo = try values.decodeIfPresent(Bool.self, forKey: .showsBigCombo) ?? showsBigCombo
        rankTarget = (try? values.decodeIfPresent(RankTarget.self, forKey: .rankTarget)) ?? rankTarget
        backdrop = (try? values.decodeIfPresent(Backdrop.self, forKey: .backdrop)) ?? backdrop
        backdropLight = (try? values.decodeIfPresent(BackdropLight.self, forKey: .backdropLight)) ?? backdropLight
        noteSize = (try? values.decodeIfPresent(NoteSize.self, forKey: .noteSize)) ?? noteSize
        noteShape = (try? values.decodeIfPresent(NoteShape.self, forKey: .noteShape)) ?? noteShape
        playerSize = (try? values.decodeIfPresent(PlayerSize.self, forKey: .playerSize)) ?? playerSize
        tintsOffbeats = try values.decodeIfPresent(Bool.self, forKey: .tintsOffbeats) ?? tintsOffbeats
        showsGhost = try values.decodeIfPresent(Bool.self, forKey: .showsGhost) ?? showsGhost
        showsTimingRing = try values.decodeIfPresent(Bool.self, forKey: .showsTimingRing) ?? showsTimingRing
        chosenTitle = (try? values.decodeIfPresent(String.self, forKey: .chosenTitle)) ?? chosenTitle
        melody = (try? values.decodeIfPresent(Instrument.self, forKey: .melody)) ?? melody
        moveTrail = (try? values.decodeIfPresent(MoveTrail.self, forKey: .moveTrail)) ?? moveTrail
        hitEffect = (try? values.decodeIfPresent(HitEffect.self, forKey: .hitEffect)) ?? hitEffect
        judgementText = (try? values.decodeIfPresent(JudgementText.self, forKey: .judgementText)) ?? judgementText
        hitLine = (try? values.decodeIfPresent(HitLineHeight.self, forKey: .hitLine)) ?? hitLine
        playSide = (try? values.decodeIfPresent(PlaySide.self, forKey: .playSide)) ?? playSide
        noteColors = (try? values.decodeIfPresent(NoteColors.self, forKey: .noteColors)) ?? noteColors
        mirrorsLanes = try values.decodeIfPresent(Bool.self, forKey: .mirrorsLanes) ?? mirrorsLanes
        shufflesNotes = try values.decodeIfPresent(Bool.self, forKey: .shufflesNotes) ?? shufflesNotes
        neverFails = try values.decodeIfPresent(Bool.self, forKey: .neverFails) ?? neverFails
        endsOnMistake = try values.decodeIfPresent(Bool.self, forKey: .endsOnMistake) ?? endsOnMistake
        retriesAtOnce = try values.decodeIfPresent(Bool.self, forKey: .retriesAtOnce) ?? retriesAtOnce
        repeatsPart = try values.decodeIfPresent(Bool.self, forKey: .repeatsPart) ?? repeatsPart
        rewindsOnMistake = try values.decodeIfPresent(Bool.self, forKey: .rewindsOnMistake) ?? rewindsOnMistake
        playsOn = try values.decodeIfPresent(Bool.self, forKey: .playsOn) ?? playsOn
        judgesStrictly = try values.decodeIfPresent(Bool.self, forKey: .judgesStrictly) ?? judgesStrictly
        hidesNotes = try values.decodeIfPresent(Bool.self, forKey: .hidesNotes) ?? hidesNotes
        remindsDaily = try values.decodeIfPresent(Bool.self, forKey: .remindsDaily) ?? remindsDaily
        reminderHour = try values.decodeIfPresent(Int.self, forKey: .reminderHour) ?? reminderHour
        weeklyGoal = (try? values.decodeIfPresent(WeeklyGoal.self, forKey: .weeklyGoal)) ?? weeklyGoal
        audioOutput = (try? values.decodeIfPresent(AudioOutput.self, forKey: .audioOutput)) ?? audioOutput
        savedOffsets = (try? values.decodeIfPresent([String: Int].self, forKey: .savedOffsets)) ?? savedOffsets
        setMusic(percent: try values.decodeIfPresent(Int.self, forKey: .musicPercent) ?? musicPercent)
        setEffects(percent: try values.decodeIfPresent(Int.self, forKey: .effectsPercent) ?? effectsPercent)
        setInputOffset(milliseconds: try values.decodeIfPresent(Int.self, forKey: .inputOffsetMilliseconds) ?? 0)
    }
}

struct SettingsStore {
    static let mineKey = "my-settings"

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

    var mine: GameSettings? {
        defaults.data(forKey: Self.mineKey).flatMap { try? JSONDecoder().decode(GameSettings.self, from: $0) }
    }

    func save(mine settings: GameSettings) {
        defaults.set(try? JSONEncoder().encode(settings), forKey: Self.mineKey)
    }
}
