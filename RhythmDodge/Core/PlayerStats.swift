import Foundation

struct PlayerStats: Codable, Equatable, Sendable {
    static let trendLimit = 20

    private(set) var plays = 0
    private(set) var clears = 0
    private(set) var fullCombos = 0
    private(set) var perfects = 0
    private(set) var bestCombo = 0
    private(set) var closeDodges = 0
    private(set) var seconds = 0.0
    private var recentAccuracies: [Double]?

    var accuracyTrend: [Double] {
        recentAccuracies ?? []
    }

    var clearRate: Double {
        plays > 0 ? Double(clears) / Double(plays) : 0
    }

    var timeText: String {
        let minutes = Int(seconds / 60)
        return minutes < 60 ? "\(minutes)분" : "\(minutes / 60)시간 \(minutes % 60)분"
    }

    mutating func add(_ result: GameResult, seconds: TimeInterval) {
        plays += 1
        perfects += result.board.count(of: .perfect)
        bestCombo = max(bestCombo, result.board.maxCombo)
        closeDodges += result.board.closeDodges
        self.seconds += max(seconds, 0)
        recentAccuracies = Array((accuracyTrend + [result.board.accuracy]).suffix(Self.trendLimit))
        guard !result.isUnranked else {
            return
        }
        clears += result.cleared ? 1 : 0
        fullCombos += result.isFullCombo ? 1 : 0
    }
}

struct PlayerStatsStore {
    private static let key = "player-stats"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> PlayerStats {
        guard let data = defaults.data(forKey: Self.key),
              let stats = try? JSONDecoder().decode(PlayerStats.self, from: data) else {
            return PlayerStats()
        }
        return stats
    }

    func save(_ stats: PlayerStats) {
        guard let data = try? JSONEncoder().encode(stats) else {
            return
        }
        defaults.set(data, forKey: Self.key)
    }
}
