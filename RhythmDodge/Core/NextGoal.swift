struct NextGoal: Equatable, Sendable {
    struct Candidate: Equatable, Sendable {
        let song: Song
        let rank: GameResult.Rank?
        let farthestPercent: Int?
    }

    let song: Song
    let text: String

    static func pick(from candidates: [Candidate]) -> NextGoal? {
        let unfinished = candidates.filter { $0.rank == nil }
        let farthest = unfinished.compactMap(\.farthestPercent).max()
        if let farthest, let tried = unfinished.first(where: { $0.farthestPercent == farthest }) {
            return NextGoal(song: tried.song, text: "\(tried.song.title) \(farthest)%까지 갔어요. 끝까지 가 보기")
        }
        if let untouched = unfinished.first {
            return NextGoal(song: untouched.song, text: "\(untouched.song.title) 처음 해 보기")
        }
        guard
            let lowest = candidates.compactMap(\.rank).min(),
            let target = lowest.next,
            let song = candidates.first(where: { $0.rank == lowest })?.song
        else {
            return nil
        }
        return NextGoal(song: song, text: "\(song.title) \(target.rawValue)등급에 도전하기")
    }
}
