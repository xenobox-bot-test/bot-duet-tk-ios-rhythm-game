struct ObstacleTrouble: Equatable, Sendable {
    static let minimumHits = 2

    let guide: NoteGuide
    let hits: Int

    var practiceTitle: String {
        "\(guide.title) 피하기 연습 · \(hits)번 부딪힘"
    }
}

extension NoteGuide {
    init(hitting obstacle: Note, in chart: Chart) {
        if obstacle.isLongWall {
            self = .longWall
        } else if obstacle.origin != nil {
            self = .slide
        } else if chart.notes.contains(where: { $0.kind == .obstacle && $0.id != obstacle.id && $0.time == obstacle.time }) {
            self = .doubleWall
        } else {
            self = .wall
        }
    }
}

extension ScoreBoard {
    var obstacleTroubles: [ObstacleTrouble] {
        NoteGuide.allCases
            .compactMap { guide in obstacleHitsByGuide[guide].map { ObstacleTrouble(guide: guide, hits: $0) } }
            .sorted { $0.hits > $1.hits }
    }

    var hardestObstacle: ObstacleTrouble? {
        obstacleTroubles.first { $0.guide != .wall && $0.hits >= ObstacleTrouble.minimumHits }
    }

    var obstacleHitsText: String? {
        let troubles = obstacleTroubles
        guard !troubles.isEmpty else {
            return nil
        }
        return "부딪힌 것: " + troubles.map { "\($0.guide.title) \($0.hits)번" }.joined(separator: ", ")
    }
}
