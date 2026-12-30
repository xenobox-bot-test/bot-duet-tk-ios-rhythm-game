import Foundation

struct DisplaySample: Equatable, Sendable {
    struct Item: Equatable, Sendable {
        let note: Note
        let progress: Double
        let isOffbeat: Bool
    }

    static let beat: TimeInterval = 0.5
    static let loop: TimeInterval = 4
    static let approach: TimeInterval = 1.4
    static let still: TimeInterval = 1.3

    private static let notes = [
        Note(id: 0, kind: .beat, lane: .left, time: 0.5),
        Note(id: 1, kind: .beat, lane: .center, time: 1),
        Note(id: 2, kind: .beat, lane: .left, time: 1.25),
        Note(id: 3, kind: .beat, lane: .right, time: 1.5),
        Note(id: 4, kind: .obstacle, lane: .center, time: 2),
        Note(id: 5, kind: .shield, lane: .left, time: 2.5),
        Note(id: 6, kind: .beat, lane: .right, time: 2.75),
        Note(id: 7, kind: .obstacle, lane: .left, time: 3.25),
        Note(id: 8, kind: .beat, lane: .center, time: 3.5),
        Note(id: 9, kind: .beat, lane: .right, time: 4)
    ]

    let items: [Item]
    let lines: [Double]

    init(at time: TimeInterval, speed: NoteSpeed) {
        let moment = time.truncatingRemainder(dividingBy: Self.loop)
        let length = Self.approach / speed.rawValue
        func progress(of hit: TimeInterval) -> Double? {
            let left = hit - moment
            return left >= 0 && left <= length ? 1 - left / length : nil
        }
        var items: [Item] = []
        for start in [0, Self.loop] {
            for note in Self.notes {
                if let progress = progress(of: start + note.time) {
                    let beats = note.time / Self.beat
                    items.append(Item(note: note, progress: progress, isOffbeat: beats != beats.rounded()))
                }
            }
        }
        self.items = items
        lines = (0...Int(2 * Self.loop / Self.beat)).compactMap { progress(of: Double($0) * Self.beat) }
    }
}
