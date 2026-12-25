import Foundation

struct NoteTrack: Sendable {
    struct Hit: Equatable, Sendable {
        let note: Note
        let judgement: Judgement
    }

    let window: JudgementWindow
    private(set) var pending: [Note]

    init(notes: [Note], window: JudgementWindow = .standard) {
        self.window = window
        pending = notes
            .filter { $0.kind == .beat }
            .sorted { ($0.time, $0.id) < ($1.time, $1.id) }
    }

    mutating func hit(lane: Lane, at time: TimeInterval) -> Hit? {
        for index in pending.indices where pending[index].lane == lane {
            let note = pending[index]
            guard let judgement = window.judgement(noteTime: note.time, inputTime: time) else {
                return nil
            }
            if judgement != .miss {
                pending.remove(at: index)
                return Hit(note: note, judgement: judgement)
            }
        }
        return nil
    }

    mutating func removeExpired(at time: TimeInterval) -> [Note] {
        let expired = pending.prefix { window.isExpired(noteTime: $0.time, at: time) }
        pending.removeFirst(expired.count)
        return Array(expired)
    }
}
