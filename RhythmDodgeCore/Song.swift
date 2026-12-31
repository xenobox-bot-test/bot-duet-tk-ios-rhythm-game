import Foundation

struct Song: Identifiable, Hashable, Sendable {
    enum Mood: Sendable {
        case dark
        case bright

        var scale: [Double] {
            switch self {
            case .dark: [0, 3, 5, 7, 10]
            case .bright: [0, 2, 4, 7, 9]
            }
        }

        var roots: [Double] {
            switch self {
            case .dark: [0, -4, 3, -2]
            case .bright: [0, -5, -3, 5]
            }
        }
    }

    var id: String
    var title: String
    var beatsPerMinute: Double
    let beatCount: Int
    var seed: UInt64
    var mood = Mood.dark
    var hue = 0.51
    var beatsPerBar = 4
    var instrument = Instrument.synth

    var beatDuration: TimeInterval {
        60 / beatsPerMinute
    }

    var length: TimeInterval {
        let leadIn = isWaltz ? Chart.waltzLeadInBeats : Chart.leadInBeats
        return Double(leadIn + beatCount) * beatDuration
    }

    var lengthText: String {
        let seconds = Int(length.rounded())
        return seconds < 60 ? "\(seconds)초" : "\(seconds / 60)분 \(seconds % 60)초"
    }

    var isWaltz: Bool {
        beatsPerBar == 3
    }

    var tempoText: String {
        "\(Int(beatsPerMinute)) BPM\(isWaltz ? " · 3박자" : "")"
    }

    func played(at rate: Double) -> Song {
        var song = self
        song.beatsPerMinute *= rate
        return song
    }

    func voiced(by chosen: Instrument?) -> Song {
        var song = self
        song.instrument = chosen ?? instrument
        return song
    }

    func reseeded(_ seed: UInt64) -> Song {
        var song = self
        song.seed = seed
        return song
    }

    func renamed(_ title: String) -> Song {
        var song = self
        song.title = title
        return song
    }

    static let library: [Song] = [
        Song(id: "neon-run", title: "네온 런", beatsPerMinute: 110, beatCount: 72, seed: 11, hue: 0.53),
        Song(id: "midnight-drive", title: "심야 질주", beatsPerMinute: 126, beatCount: 96, seed: 23, hue: 0.683),
        Song(id: "red-wave", title: "붉은 파도", beatsPerMinute: 142, beatCount: 112, seed: 47, hue: 0.92),
        Song(id: "dawn-walk", title: "새벽 산책", beatsPerMinute: 96, beatCount: 64, seed: 71, mood: .bright, hue: 0.122, instrument: .musicBox),
        Song(id: "star-storm", title: "별빛 폭풍", beatsPerMinute: 148, beatCount: 128, seed: 89, mood: .bright, hue: 0.8),
        Song(id: "summer-rain", title: "여름 소나기", beatsPerMinute: 120, beatCount: 80, seed: 101, mood: .bright, hue: 0.326, instrument: .guitar),
        Song(id: "last-train", title: "마지막 열차", beatsPerMinute: 134, beatCount: 104, seed: 131, hue: 0.224, instrument: .organ),
        Song(id: "seaside", title: "바닷가 오후", beatsPerMinute: 104, beatCount: 72, seed: 157, mood: .bright, hue: 0.428, instrument: .guitar),
        Song(id: "thunder", title: "천둥 소리", beatsPerMinute: 146, beatCount: 132, seed: 170, hue: 0.632),
        Song(id: "moon-waltz", title: "달빛 왈츠", beatsPerMinute: 116, beatCount: 90, seed: 227, hue: 0.74, beatsPerBar: 3, instrument: .musicBox),
        Song(id: "carousel", title: "회전목마", beatsPerMinute: 138, beatCount: 120, seed: 211, mood: .bright, hue: 0.02, beatsPerBar: 3, instrument: .organ),
        Song(id: "firefly", title: "반딧불 숲", beatsPerMinute: 88, beatCount: 64, seed: 283, mood: .bright, hue: 0.275, instrument: .musicBox),
        Song(id: "fireworks", title: "불꽃놀이", beatsPerMinute: 140, beatCount: 124, seed: 293, hue: 0.86),
        Song(id: "market", title: "골목 시장", beatsPerMinute: 124, beatCount: 88, seed: 317, mood: .bright, hue: 0.173, instrument: .guitar),
        Song(id: "cathedral", title: "오래된 성당", beatsPerMinute: 100, beatCount: 76, seed: 337, hue: 0.975, instrument: .organ),
        Song(id: "snowy-night", title: "눈 오는 밤", beatsPerMinute: 92, beatCount: 68, seed: 367, mood: .bright, hue: 0.581, instrument: .musicBox),
        Song(id: "forest-run", title: "숲속 달리기", beatsPerMinute: 130, beatCount: 100, seed: 389, mood: .bright, hue: 0.377, instrument: .guitar),
        Song(id: "aurora", title: "오로라", beatsPerMinute: 118, beatCount: 92, seed: 409, hue: 0.479, instrument: .musicBox),
        Song(id: "sunrise", title: "해돋이", beatsPerMinute: 108, beatCount: 84, seed: 431, mood: .bright, hue: 0.071, beatsPerBar: 3, instrument: .guitar)
    ]
}

enum Difficulty: String, CaseIterable, Identifiable, Codable, Sendable {
    case easy
    case normal
    case hard
    case master

    var id: String { rawValue }

    var title: String {
        switch self {
        case .easy: "쉬움"
        case .normal: "보통"
        case .hard: "어려움"
        case .master: "마스터"
        }
    }

    var harder: Difficulty? {
        switch self {
        case .easy: .normal
        case .normal: .hard
        case .hard: .master
        case .master: nil
        }
    }

    var easier: Difficulty? {
        switch self {
        case .easy: nil
        case .normal: .easy
        case .hard: .normal
        case .master: .hard
        }
    }

    var approachTime: TimeInterval {
        switch self {
        case .easy: 2.0
        case .normal: 1.6
        case .hard: 1.2
        case .master: 1.0
        }
    }
}
