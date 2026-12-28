struct SongRecord: Equatable, Identifiable, Sendable {
    struct Level: Equatable, Identifiable, Sendable {
        let difficulty: Difficulty
        let runs: [RankedRun]
        let badge: ComboBadge?
        let farthestPercent: Int?

        var id: Difficulty {
            difficulty
        }

        var title: String {
            badge.map { "\(difficulty.title) · \($0.rawValue)" } ?? difficulty.title
        }

        var emptyText: String {
            farthestPercent.map { "\($0)%까지 가 봤어요" } ?? "아직 기록이 없어요"
        }
    }

    let song: Song
    let overview: RankOverview
    let levels: [Level]
    let turboLevels: [Level]

    var id: String {
        song.id
    }
}

extension HighScoreStore {
    func songRecord(for song: Song) -> SongRecord {
        SongRecord(
            song: song,
            overview: rankOverview(for: song),
            levels: levels(for: song),
            turboLevels: song.turbo.map { levels(for: $0).filter { !$0.runs.isEmpty } } ?? []
        )
    }

    private func levels(for song: Song) -> [SongRecord.Level] {
        Difficulty.allCases.map { difficulty in
            SongRecord.Level(
                difficulty: difficulty,
                runs: topRuns(for: song, difficulty: difficulty),
                badge: comboBadge(for: song, difficulty: difficulty),
                farthestPercent: farthestPercent(for: song, difficulty: difficulty)
            )
        }
    }
}
