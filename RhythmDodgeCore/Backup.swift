import Foundation

struct Backup {
    static let version = 1

    private static let versionKey = "rhythm-dodge-backup"
    private static let recordsKey = "records"
    private static let statsKey = "player-stats"
    private static let keys: Set = ["settings", SettingsStore.mineKey, statsKey, "daily-missions"]
    private static let prefixes = [
        "daily.", "selection.", "progress.", "endless-", "course-best.", "top-runs.", "farthest-percent.",
        "best-pace.", "mistakes.", "all-perfect.", "full-combo.", "best-rank.", "best-score."
    ]

    let stats: PlayerStats
    private let records: [String: Any]

    init(defaults: UserDefaults = .standard) {
        self.init(records: defaults.dictionaryRepresentation().filter { Self.isRecord($0.key) })
    }

    init?(data: Data) {
        guard let file = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              file[Self.versionKey] as? Int == Self.version,
              let records = file[Self.recordsKey] as? [String: Any] else {
            return nil
        }
        self.init(records: records.filter { Self.isRecord($0.key) })
    }

    private init(records: [String: Any]) {
        self.records = records
        let saved = records[Self.statsKey] as? Data
        stats = saved.flatMap { try? JSONDecoder().decode(PlayerStats.self, from: $0) } ?? PlayerStats()
    }

    var data: Data? {
        let file: [String: Any] = [Self.versionKey: Self.version, Self.recordsKey: records]
        return try? PropertyListSerialization.data(fromPropertyList: file, format: .binary, options: 0)
    }

    var summary: String {
        "\(PlayerLevel(stats: stats).text), \(stats.plays.formatted())판, 클리어 \(stats.clears.formatted())번"
    }

    func restore(to defaults: UserDefaults = .standard) {
        for key in defaults.dictionaryRepresentation().keys where Self.isRecord(key) {
            defaults.removeObject(forKey: key)
        }
        for (key, value) in records {
            defaults.set(value, forKey: key)
        }
    }

    private static func isRecord(_ key: String) -> Bool {
        keys.contains(key) || prefixes.contains { key.hasPrefix($0) }
    }
}
