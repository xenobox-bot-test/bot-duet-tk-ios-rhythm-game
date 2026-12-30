import Foundation

enum Endless {
    struct Stage: Equatable, Sendable {
        let difficulty: Difficulty
        let beats: Int
    }

    static let id = "endless"
    static let title = "끝없는 도전"
    static let approachTime: TimeInterval = 1.3
    static let stages = [
        Stage(difficulty: .easy, beats: 48),
        Stage(difficulty: .normal, beats: 64),
        Stage(difficulty: .hard, beats: 96)
    ] + Array(repeating: Stage(difficulty: .master, beats: 128), count: 6)

    static func song(seed: UInt64) -> Song {
        Song(
            id: id,
            title: title,
            beatsPerMinute: 124,
            beatCount: stages.map(\.beats).reduce(0, +),
            seed: seed,
            hue: 0.6
        )
    }

    static func chart(for song: Song) -> Chart {
        var generator = SeededGenerator(seed: song.seed)
        var notes: [Note] = []
        var start = 0.0
        for stage in stages {
            let part = Song(
                id: song.id,
                title: song.title,
                beatsPerMinute: song.beatsPerMinute,
                beatCount: stage.beats,
                seed: generator.next()
            )
            for note in Chart(song: part, difficulty: stage.difficulty).notes {
                notes.append(
                    Note(
                        id: notes.count,
                        kind: note.kind,
                        lane: note.lane,
                        time: start + note.time,
                        hold: note.hold,
                        origin: note.origin
                    )
                )
            }
            start += Double(stage.beats + Chart.leadInBeats) * song.beatDuration
        }
        return Chart(
            notes: notes,
            approachTime: approachTime,
            duration: start + 2 * song.beatDuration,
            beatDuration: song.beatDuration
        )
    }

    static func difficulty(at time: TimeInterval) -> Difficulty {
        let beatDuration = song(seed: 0).beatDuration
        var end = 0.0
        for stage in stages {
            end += Double(stage.beats + Chart.leadInBeats) * beatDuration
            if time < end {
                return stage.difficulty
            }
        }
        return .master
    }

    static func statusText(seconds: Int, best: Int) -> String {
        let text = "\(timeText(seconds)) · \(difficulty(at: Double(seconds)).title)"
        guard best > 0 else {
            return text
        }
        return seconds > best ? "\(text) · 신기록!" : "\(text) · 최고 \(timeText(best))"
    }

    static func timeText(_ seconds: Int) -> String {
        let rest = seconds % 60
        return "\(seconds / 60):\(rest < 10 ? "0" : "")\(rest)"
    }

    static func rank(for seconds: Int) -> GameResult.Rank {
        switch seconds {
        case 240...: .s
        case 150...: .a
        case 75...: .b
        default: .c
        }
    }
}
