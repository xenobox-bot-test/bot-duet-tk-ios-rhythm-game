import Foundation

struct ComputerRival: Equatable, Sendable {
    static let name = "컴퓨터"
    static let looseOffset = 0.06...0.08
    static let missShare = 0.3

    static let ranks: [GameResult.Rank] = [.c, .b, .a, .s]

    let rank: GameResult.Rank
    let run: SavedRun
    let pace: ScorePace

    init(song: Song, difficulty: Difficulty, rank: GameResult.Rank) {
        let rank = max(rank, .c)
        let inputs = Self.inputs(
            for: Chart(playing: song, difficulty: difficulty, noteSeed: nil),
            accuracy: Self.accuracy(for: rank),
            seed: song.seed ^ UInt64(Self.accuracy(for: rank) * 1000)
        )
        let pace = Self.run(score: 0, inputs).pace(of: song, difficulty)
        self.rank = rank
        self.pace = pace
        run = Self.run(score: pace.scores.last ?? 0, inputs)
    }

    var target: FriendTarget {
        FriendTarget(score: run.score, rival: Self.name)
    }

    var introText: String {
        "\(rank.rawValue)등급 컴퓨터와 겨루기 · \(run.score.formatted())점을 넘어 보세요"
    }

    func ghost(isMirrored: Bool) -> GhostPath {
        GhostPath(run: run, isMirrored: isMirrored, friendPace: pace)
    }

    func stronger(after score: Int) -> GameResult.Rank? {
        score > run.score ? rank.next : nil
    }

    static func title(for rank: GameResult.Rank, matching best: GameResult.Rank?) -> String {
        rank == max(best ?? .c, .c) ? "\(rank.rawValue)등급 · 내 실력" : "\(rank.rawValue)등급"
    }

    static func accuracy(for rank: GameResult.Rank) -> Double {
        switch rank {
        case .s: 0.97
        case .a: 0.9
        case .b: 0.78
        case .c, .failed: 0.62
        }
    }

    private static func run(score: Int, _ inputs: [PlayedInput]) -> SavedRun {
        SavedRun(
            score: score,
            inputs: inputs,
            inputOffset: 0,
            rules: GameRules(),
            isMirrored: false,
            speed: .normal,
            noteSeed: nil
        )
    }

    private static func inputs(for chart: Chart, accuracy: Double, seed: UInt64) -> [PlayedInput] {
        var generator = SeededGenerator(seed: seed)
        let hits = chart.notes.filter { $0.kind.isHittable }
        let walls = chart.notes.filter { $0.kind == .obstacle }
        let lost = Double(hits.count) * (1 - accuracy)
        let misses = Int(lost * missShare)
        let goods = Int((lost - Double(misses)) / 0.4)
        let order = hits.map(\.time).shuffled(using: &generator)
        let missed = Set(order.prefix(misses))
        let loose = Set(order.dropFirst(misses).prefix(goods))
        let moves = AutoPlayer(chart: chart).moves
        var last = -TimeInterval.infinity
        var inputs: [PlayedInput] = []
        for (index, move) in moves.enumerated() {
            var time = move.time
            if loose.contains(move.time) {
                let offset = Double.random(in: looseOffset, using: &generator)
                let sides = Bool.random(using: &generator) ? [offset, -offset] : [-offset, offset]
                let next = index + 1 < moves.count ? moves[index + 1].time : .infinity
                for side in sides where time == move.time {
                    let shifted = move.time + side
                    let span = min(shifted, move.time)...max(shifted, move.time)
                    if shifted > last, shifted < next, !isBlocked(move.lane, during: span, by: walls) {
                        time = shifted
                    }
                }
            }
            last = time
            inputs.append(
                PlayedInput(
                    action: missed.contains(move.time) ? .slide : .tap,
                    lane: move.lane,
                    inputTime: time,
                    engineTime: time
                )
            )
        }
        return inputs
    }

    private static func isBlocked(_ lane: Lane, during span: ClosedRange<TimeInterval>, by walls: [Note]) -> Bool {
        walls.contains { wall in
            wall.lane == lane
                && wall.time - GameEngine.obstacleHalfWidth < span.upperBound
                && wall.endTime + GameEngine.obstacleHalfWidth > span.lowerBound
        }
    }
}
