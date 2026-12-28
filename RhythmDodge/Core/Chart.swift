import Foundation

struct BeatLine: Equatable, Sendable {
    let progress: Double
    let isBarStart: Bool
}

struct Chart: Equatable, Sendable {
    static let leadInBeats = 5
    static let waltzLeadInBeats = 6
    static let waltzRestRate = 0.4
    static let minimumObstacleGap: TimeInterval = 0.4
    static let shieldInterval = 16
    static let heartInterval = 32
    static let heartOffset = 24
    static let boltInterval = 32
    static let boltOffset = 10
    static let holdInterval = 8
    static let holdOffset = 5
    static let holdBeats = 1.25
    static let beatsPerHold = 2.0
    static let sectionLead: TimeInterval = 4
    static let slowRate = 0.75

    let notes: [Note]
    let approachTime: TimeInterval
    let duration: TimeInterval
    let beatDuration: TimeInterval
    let beatsPerBar: Int?

    init(
        notes: [Note],
        approachTime: TimeInterval,
        duration: TimeInterval,
        beatDuration: TimeInterval = 0.5,
        beatsPerBar: Int? = nil
    ) {
        self.notes = notes.sorted { ($0.time, $0.id) < ($1.time, $1.id) }
        self.approachTime = approachTime
        self.duration = duration
        self.beatDuration = beatDuration
        self.beatsPerBar = beatsPerBar
    }

    init(song: Song, difficulty: Difficulty) {
        var generator = SeededGenerator(seed: song.seed)
        let beatPositions = Self.beatPositions(of: song, difficulty: difficulty, using: &generator)
        let leadIn = Double(song.isWaltz ? Self.waltzLeadInBeats : Self.leadInBeats)
        var notes: [Note] = []
        var lane = Lane.center

        for (index, position) in beatPositions.enumerated() {
            let time = (leadIn + position) * song.beatDuration
            lane = Lane.allCases.filter { $0 != lane || difficulty == .easy }.randomElement(using: &generator) ?? lane
            let kind = Self.kind(at: index)
            let isHold = Self.isHold(index)
            notes.append(
                Note(
                    id: notes.count,
                    kind: kind,
                    lane: lane,
                    time: time,
                    hold: isHold ? Self.holdBeats * song.beatDuration : 0
                )
            )

            guard !isHold, index + 1 < beatPositions.count else {
                continue
            }
            let gap = (beatPositions[index + 1] - position) * song.beatDuration
            if gap >= Self.minimumObstacleGap, Double.random(in: 0..<1, using: &generator) < difficulty.obstacleRate {
                notes.append(Note(id: notes.count, kind: .obstacle, lane: lane, time: time + gap / 2))
            }
        }

        let lastTime = notes.last?.time ?? 0
        notes += Self.secondWalls(for: notes, rate: difficulty.doubleWallRate, seed: song.seed)
        notes = Self.sliding(notes, rate: difficulty.slideRate, seed: song.seed)
        self.init(
            notes: notes,
            approachTime: difficulty.approachTime,
            duration: lastTime + 2 * song.beatDuration,
            beatDuration: song.beatDuration,
            beatsPerBar: song.beatsPerBar
        )
    }

    func beatLines(at time: TimeInterval) -> [BeatLine] {
        guard let beatsPerBar, beatDuration > 0 else {
            return []
        }
        let first = max(Int((time / beatDuration).rounded(.up)), 0)
        let last = Int((min(time + approachTime, duration) / beatDuration).rounded(.down))
        guard first <= last else {
            return []
        }
        return (first...last).map { beat in
            BeatLine(
                progress: 1 - (Double(beat) * beatDuration - time) / approachTime,
                isBarStart: beat.isMultiple(of: beatsPerBar)
            )
        }
    }

    func paced(by speed: NoteSpeed) -> Chart {
        let firstTime = notes.first?.time ?? .infinity
        return Chart(
            notes: notes,
            approachTime: min(approachTime / speed.rawValue, max(firstTime, approachTime)),
            duration: duration,
            beatDuration: beatDuration,
            beatsPerBar: beatsPerBar
        )
    }

    func sectionStart(before failure: TimeInterval) -> TimeInterval? {
        let start = failure - Self.sectionLead
        guard let opening = notes.first?.time, start > opening else {
            return nil
        }
        return start
    }

    func section(from start: TimeInterval) -> Chart {
        Chart(
            notes: notes.filter { $0.time >= start },
            approachTime: approachTime,
            duration: duration,
            beatDuration: beatDuration,
            beatsPerBar: beatsPerBar
        )
    }

    func mirrored() -> Chart {
        Chart(
            notes: notes.map { note in
                Note(
                    id: note.id,
                    kind: note.kind,
                    lane: note.lane.mirrored,
                    time: note.time,
                    hold: note.hold,
                    origin: note.origin?.mirrored
                )
            },
            approachTime: approachTime,
            duration: duration,
            beatDuration: beatDuration,
            beatsPerBar: beatsPerBar
        )
    }

    func played(at rate: Double) -> Chart {
        Chart(
            notes: notes.map { note in
                Note(
                    id: note.id,
                    kind: note.kind,
                    lane: note.lane,
                    time: note.time / rate,
                    hold: note.hold / rate,
                    origin: note.origin
                )
            },
            approachTime: approachTime / rate,
            duration: duration / rate,
            beatDuration: beatDuration / rate,
            beatsPerBar: beatsPerBar
        )
    }

    private static func beatPositions(
        of song: Song,
        difficulty: Difficulty,
        using generator: inout SeededGenerator
    ) -> [Double] {
        var positions: [Double] = []
        let stride = song.isWaltz && difficulty == .easy ? song.beatsPerBar : difficulty.beatStride
        for beat in Swift.stride(from: 0, to: song.beatCount, by: stride) {
            if song.isWaltz, difficulty == .normal, beat % song.beatsPerBar == 2,
               Double.random(in: 0..<1, using: &generator) < waltzRestRate {
                continue
            }
            positions.append(Double(beat))
            if Double.random(in: 0..<1, using: &generator) < difficulty.offbeatRate {
                positions.append(Double(beat) + 0.5)
            }
        }
        return positions.reduce(into: [Double]()) { kept, position in
            if let last = kept.last, isHold(kept.count - 1), position < last + beatsPerHold {
                return
            }
            kept.append(position)
        }
    }

    private static func secondWalls(for notes: [Note], rate: Double, seed: UInt64) -> [Note] {
        guard rate > 0 else {
            return []
        }
        var generator = SeededGenerator(seed: ~seed)
        var walls: [Note] = []
        for (index, note) in notes.enumerated() where note.kind == .obstacle {
            guard Double.random(in: 0..<1, using: &generator) < rate,
                  let next = notes[(index + 1)...].first(where: { $0.kind.isHittable }),
                  let lane = Lane.allCases.first(where: { $0 != note.lane && $0 != next.lane }) else {
                continue
            }
            walls.append(Note(id: notes.count + walls.count, kind: .obstacle, lane: lane, time: note.time))
        }
        return walls
    }

    private static func sliding(_ notes: [Note], rate: Double, seed: UInt64) -> [Note] {
        guard rate > 0 else {
            return notes
        }
        var generator = SeededGenerator(seed: seed ^ 0x51D3)
        let walls = Dictionary(grouping: notes.filter { $0.kind == .obstacle }, by: \.time)
        return notes.map { note in
            guard walls[note.time]?.count == 1, note.kind == .obstacle,
                  Double.random(in: 0..<1, using: &generator) < rate else {
                return note
            }
            var sliding = note
            sliding.origin = Lane.allCases
                .filter { abs($0.rawValue - note.lane.rawValue) == 1 }
                .randomElement(using: &generator)
            return sliding
        }
    }

    private static func kind(at index: Int) -> Note.Kind {
        if (index + 1).isMultiple(of: shieldInterval) {
            return .shield
        }
        if (index + 1) % boltInterval == boltOffset {
            return .bolt
        }
        return (index + 1) % heartInterval == heartOffset ? .heart : .beat
    }

    private static func isHold(_ index: Int) -> Bool {
        (index + 1) % holdInterval == holdOffset
    }
}

private extension Difficulty {
    var beatStride: Int {
        self == .easy ? 2 : 1
    }

    var offbeatRate: Double {
        switch self {
        case .easy, .normal: 0
        case .hard: 0.3
        case .master: 0.5
        }
    }

    var obstacleRate: Double {
        switch self {
        case .easy: 0.35
        case .normal: 0.45
        case .hard: 0.7
        case .master: 0.9
        }
    }

    var slideRate: Double {
        switch self {
        case .easy, .normal: 0
        case .hard: 0.25
        case .master: 0.4
        }
    }

    var doubleWallRate: Double {
        switch self {
        case .easy, .normal: 0
        case .hard: 0.35
        case .master: 0.6
        }
    }
}
