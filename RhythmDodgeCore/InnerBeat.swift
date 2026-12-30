import Foundation

struct InnerBeat: Equatable, Sendable {
    static let title = "박자 감각"
    static let guideBeats = 8
    static let silentBeats = 16
    static let requiredTaps = 12
    static let driftBeats = 4
    static let steadyDrift = 20

    let average: Int
    let drift: Int

    init(average: Int, drift: Int) {
        self.average = average
        self.drift = drift
    }

    init?(taps: [TimeInterval], beatDuration: TimeInterval) {
        let beats = Self.guideBeats + Self.silentBeats
        guard beatDuration > 0, taps.count <= beats * 3 / 2 else {
            return nil
        }
        let guides = Self.offsets(of: taps, from: 0..<Self.guideBeats, beatDuration, habit: 0).sorted()
        guard guides.count >= Self.guideBeats / 2 else {
            return nil
        }
        let habit = guides[guides.count / 2]
        let alone = Self.offsets(of: taps, from: Self.guideBeats..<beats, beatDuration, habit: habit)
        guard alone.count >= Self.requiredTaps else {
            return nil
        }
        average = Self.milliseconds(alone.map(abs))
        drift = Self.milliseconds(alone.suffix(Self.driftBeats))
    }

    static func chart(for song: Song) -> Chart {
        let notes = (0..<guideBeats).map { index in
            Note(id: index, kind: .beat, lane: .center, time: time(of: index, song.beatDuration))
        }
        return Chart(
            notes: notes,
            approachTime: 1.6,
            duration: time(of: guideBeats + silentBeats, song.beatDuration),
            beatDuration: song.beatDuration
        )
    }

    static func silentStart(for song: Song) -> TimeInterval {
        time(of: guideBeats, song.beatDuration) - song.beatDuration / 2
    }

    static func time(of beat: Int, _ beatDuration: TimeInterval) -> TimeInterval {
        Double(Chart.leadInBeats + beat) * beatDuration
    }

    var text: String {
        switch average {
        case ...15: "몸속에 메트로놈이 있어요!"
        case ...30: "박자가 아주 탄탄해요"
        case ...60: "박자를 잘 지키고 있어요"
        default: "박자가 조금 흔들려요"
        }
    }

    var driftText: String {
        if abs(drift) <= Self.steadyDrift {
            return "끝까지 빠르기가 거의 그대로였어요"
        }
        return drift < 0 ? "음악이 꺼진 뒤 점점 빨라졌어요" : "음악이 꺼진 뒤 점점 느려졌어요"
    }

    private static func offsets(
        of taps: [TimeInterval],
        from beats: Range<Int>,
        _ beatDuration: TimeInterval,
        habit: TimeInterval
    ) -> [TimeInterval] {
        beats.compactMap { beat in
            let target = time(of: beat, beatDuration) + habit
            let closest = taps.map { $0 - target }.min { abs($0) < abs($1) }
            return closest.flatMap { abs($0) < beatDuration / 2 ? $0 : nil }
        }
    }

    private static func milliseconds(_ offsets: some Collection<TimeInterval>) -> Int {
        Int((offsets.reduce(0, +) / Double(max(offsets.count, 1)) * 1000).rounded())
    }
}
