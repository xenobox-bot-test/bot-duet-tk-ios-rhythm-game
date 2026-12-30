import Foundation

struct RivalInvite: Equatable, Sendable {
    let song: Song
    let difficulty: Difficulty
    let score: Int

    var savedText: String {
        "\(song.title) \(difficulty.title)에서 \(score.formatted())점을 넘어 보세요"
    }
}

extension RivalInvite {
    private static let excluded = [PlayChallenge.shuffled.title, "구간 연습", "실패 없이 하기"]

    init?(text: String) {
        let invites = text.split(separator: "\n").lazy.compactMap { Self.invite(in: String($0)) }
        guard let invite = invites.first else {
            return nil
        }
        self = invite
    }

    private static func invite(in line: String) -> RivalInvite? {
        guard excluded.allSatisfy({ !line.contains($0) }) else {
            return nil
        }
        for song in Song.library {
            for difficulty in Difficulty.allCases {
                if let head = line.range(of: "Rhythm Dodge \(song.title)(\(difficulty.title)"),
                   let points = score(in: line[head.upperBound...]) {
                    return RivalInvite(song: song, difficulty: difficulty, score: points)
                }
            }
        }
        return nil
    }

    private static func score(in rest: Substring) -> Int? {
        guard let close = rest.firstIndex(of: ")"), let end = rest[close...].firstIndex(of: "점") else {
            return nil
        }
        return FriendTarget(text: String(rest[close..<end]))?.score
    }
}
