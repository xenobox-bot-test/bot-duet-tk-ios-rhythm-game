import Foundation

struct NoteSpawner: Sendable {
    let approachTime: TimeInterval
    private var upcoming: ArraySlice<Note>

    init(chart: Chart) {
        approachTime = chart.approachTime
        upcoming = chart.notes[...]
    }

    mutating func notesDue(at time: TimeInterval) -> [Note] {
        let due = upcoming.prefix { $0.time - approachTime <= time }
        upcoming = upcoming.dropFirst(due.count)
        return Array(due)
    }

    func progress(of note: Note, at time: TimeInterval) -> Double {
        1 - (note.time - time) / approachTime
    }
}
