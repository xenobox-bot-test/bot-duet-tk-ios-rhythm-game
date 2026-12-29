import Foundation

extension Chart {
    static let focusPattern = [true, true, true, false, false]

    func focused(on lane: Lane) -> Chart {
        var generator = SeededGenerator(seed: UInt64(notes.count) &* 31 &+ UInt64(lane.rawValue))
        let others = Lane.allCases.filter { $0 != lane }
        var pattern: [Bool] = []
        var lastHit = Lane.center
        var wallTimes: Set<TimeInterval> = []
        var focused: [Note] = []
        for note in notes where !note.isLongWall {
            let newLane: Lane
            if note.kind.isHittable {
                if pattern.isEmpty {
                    pattern = Self.focusPattern.shuffled(using: &generator)
                }
                newLane = pattern.removeLast() ? lane : others.randomElement(using: &generator) ?? lane
                lastHit = newLane
            } else {
                guard wallTimes.insert(note.time).inserted else {
                    continue
                }
                newLane = lastHit
            }
            focused.append(Note(id: focused.count, kind: note.kind, lane: newLane, time: note.time, hold: note.hold))
        }
        return Chart(
            notes: focused,
            approachTime: approachTime,
            duration: duration,
            beatDuration: beatDuration,
            beatsPerBar: beatsPerBar
        )
    }
}
