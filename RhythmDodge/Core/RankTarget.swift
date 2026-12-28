import Foundation

enum RankTarget: String, CaseIterable, Codable, Identifiable, Sendable {
    case off
    case b
    case a
    case s

    var id: Self { self }

    var rank: GameResult.Rank? {
        switch self {
        case .off: nil
        case .b: .b
        case .a: .a
        case .s: .s
        }
    }

    var title: String {
        rank?.rawValue ?? "없음"
    }

    func missesLeft(for board: ScoreBoard, noteCount: Int) -> Int? {
        guard let rank, noteCount > 0, !(rank == .s && board.obstacleHits > 0) else {
            return nil
        }
        let lost = Double(board.count(of: .miss)) + Double(board.count(of: .good)) * 0.4
        let spare = Double(noteCount) * (1 - rank.requiredAccuracy) - lost
        return spare < -0.0001 ? nil : Int(spare + 0.0001)
    }

    func text(for board: ScoreBoard, noteCount: Int) -> String? {
        guard let rank, noteCount > 0 else {
            return nil
        }
        guard let left = missesLeft(for: board, noteCount: noteCount) else {
            return "목표 \(rank.rawValue)등급은 다음 판에"
        }
        return left > 0
            ? "목표 \(rank.rawValue)등급 · \(left)번 더 놓쳐도 돼요"
            : "목표 \(rank.rawValue)등급 · 이제 놓치면 안 돼요"
    }

    func resultText(for result: GameResult) -> String? {
        guard let rank, result.cleared, result.survivedSeconds == nil, !result.isSection, result.rank >= rank else {
            return nil
        }
        return "목표 \(rank.rawValue)등급 달성!"
    }
}
