import Foundation

struct SharedRun: Codable, Equatable, Sendable {
    static let version = 1
    static let sizeLimit = 4_000_000
    static let inputLimit = 20_000

    private let version: Int
    private let songID: String
    let difficulty: Difficulty
    let run: SavedRun

    init?(run: SavedRun, song: Song, difficulty: Difficulty) {
        guard run.noteSeed == nil, SavedRunStore.keepsRuns(of: song) else {
            return nil
        }
        version = Self.version
        songID = song.id
        self.difficulty = difficulty
        self.run = run
    }

    init?(data: Data) {
        guard data.count <= Self.sizeLimit,
              let shared = try? PropertyListDecoder().decode(SharedRun.self, from: data),
              shared.isUsable else {
            return nil
        }
        self = shared
    }

    var data: Data? {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        return try? encoder.encode(self)
    }

    var song: Song? {
        let versions = Song.library + Song.library.compactMap(\.turbo)
        return versions.first { $0.id == songID }
    }

    var savedText: String {
        let title = song?.title ?? ""
        return "\(title)(\(difficulty.title)) \(run.score.formatted())점, 이제 이 곡에서 친구 그림자가 함께 달려요"
    }

    private var isUsable: Bool {
        version == Self.version && song != nil && run.noteSeed == nil && run.score > 0
            && !run.inputs.isEmpty && run.inputs.count <= Self.inputLimit
            && run.inputOffset.isFinite && run.rules.isPlayable
            && run.inputs.allSatisfy { $0.engineTime.isFinite && $0.inputTime.isFinite }
    }
}
