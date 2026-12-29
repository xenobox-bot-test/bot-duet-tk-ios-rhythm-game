import Foundation

extension NoteGuide {
    var trialChart: Chart {
        let notes: [Note] = switch self {
        case .beat: PracticeStage.hit.chart.notes
        case .hold: PracticeStage.hold.chart.notes
        case .shield: PracticeStage.shield.chart.notes
        case .heart, .bolt:
            [
                Note(id: 0, kind: kind, lane: .left, time: 2.4),
                Note(id: 1, kind: kind, lane: .right, time: 4)
            ]
        case .wall:
            [
                Note(id: 0, kind: .obstacle, lane: .center, time: 2.4),
                Note(id: 1, kind: .obstacle, lane: .left, time: 4)
            ]
        case .longWall:
            [
                Note(id: 0, kind: .beat, lane: .left, time: 2.2),
                Note(id: 1, kind: .obstacle, lane: .center, time: 2.6, hold: 1.8),
                Note(id: 2, kind: .beat, lane: .right, time: 3.4),
                Note(id: 3, kind: .beat, lane: .left, time: 4.2)
            ]
        case .slide:
            [
                Note(id: 0, kind: .obstacle, lane: .center, time: 2.4, origin: .left),
                Note(id: 1, kind: .obstacle, lane: .left, time: 4.2, origin: .center)
            ]
        case .doubleWall:
            [
                Note(id: 0, kind: .obstacle, lane: .left, time: 2.4),
                Note(id: 1, kind: .obstacle, lane: .center, time: 2.4),
                Note(id: 2, kind: .obstacle, lane: .center, time: 4.2),
                Note(id: 3, kind: .obstacle, lane: .right, time: 4.2)
            ]
        }
        return Chart(notes: notes, approachTime: 1.8, duration: (notes.map(\.endTime).max() ?? 0) + 0.8)
    }

    func isPassed(with board: ScoreBoard) -> Bool {
        switch self {
        case .beat: PracticeStage.hit.isPassed(with: board)
        case .hold: PracticeStage.hold.isPassed(with: board)
        case .shield: PracticeStage.shield.isPassed(with: board)
        case .heart, .bolt: board.bonusNotes > 0
        case .wall, .slide, .doubleWall: board.obstacleHits == 0
        case .longWall: board.obstacleHits == 0 && board.hitCount >= 2
        }
    }
}
