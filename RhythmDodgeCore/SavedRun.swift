import Foundation

struct SavedRun: Codable, Equatable, Sendable {
    let score: Int
    let inputs: [PlayedInput]
    let inputOffset: TimeInterval
    let rules: GameRules
    let isMirrored: Bool
    let speed: NoteSpeed
    let noteSeed: UInt64?

    func chart(of song: Song, _ difficulty: Difficulty) -> Chart {
        let original = Chart(playing: song, difficulty: difficulty, noteSeed: noteSeed)
        return (isMirrored ? original.mirrored() : original).paced(by: speed)
    }

    func pace(of song: Song, _ difficulty: Difficulty) -> ScorePace {
        let notes = chart(of: song, difficulty)
        var engine = GameEngine(chart: notes, window: rules.window, inputOffset: inputOffset, rules: rules)
        var pace = ScorePace()
        var played = 0
        for step in 1...ScorePace.steps {
            let time = notes.duration * Double(step) / Double(ScorePace.steps)
            while played < inputs.count, inputs[played].engineTime <= time {
                _ = engine.play(inputs[played])
                played += 1
            }
            _ = engine.advance(to: time)
            pace.record(score: engine.board.score, progress: (Double(step) + 0.01) / Double(ScorePace.steps))
        }
        return pace
    }
}

struct SavedRunStore: Sendable {
    private let folder: URL

    static let friends = SavedRunStore(folder: .applicationSupportDirectory.appending(path: "friend-runs"))

    init(folder: URL = .applicationSupportDirectory.appending(path: "best-runs")) {
        self.folder = folder
    }

    static func keepsRuns(of song: Song) -> Bool {
        song.original != nil || Song.library.contains(song)
    }

    func save(_ run: SavedRun, of song: Song, _ difficulty: Difficulty) {
        guard Self.keepsRuns(of: song) else {
            return
        }
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        guard let data = try? encoder.encode(run) else {
            return
        }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: file(for: song, difficulty), options: .atomic)
    }

    func run(of song: Song, _ difficulty: Difficulty) -> SavedRun? {
        guard Self.keepsRuns(of: song), let data = try? Data(contentsOf: file(for: song, difficulty)) else {
            return nil
        }
        return try? PropertyListDecoder().decode(SavedRun.self, from: data)
    }

    func forget(_ song: Song) {
        for version in [song, song.turbo].compactMap({ $0 }) {
            for difficulty in Difficulty.allCases {
                try? FileManager.default.removeItem(at: file(for: version, difficulty))
            }
        }
    }

    private func file(for song: Song, _ difficulty: Difficulty) -> URL {
        folder.appending(path: "\(song.id)-\(difficulty.rawValue).plist")
    }
}
