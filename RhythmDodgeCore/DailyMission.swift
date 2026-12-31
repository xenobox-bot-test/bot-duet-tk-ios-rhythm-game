import Foundation

struct DailyMission: Identifiable, Hashable, Sendable {
    enum Kind: String, CaseIterable, Sendable {
        case plays
        case clears
        case perfects
        case fevers
        case closeDodges
        case holds
        case bonusNotes
        case fullCombos
        case picks

        var targets: [Int] {
            switch self {
            case .plays: [3, 5]
            case .clears: [2, 3]
            case .perfects: [100, 200]
            case .fevers: [2, 4]
            case .closeDodges: [5, 10]
            case .holds: [10, 20]
            case .bonusNotes: [10, 20]
            case .fullCombos: [1, 2]
            case .picks: [1]
            }
        }

        var icon: String {
            switch self {
            case .plays: "play.fill"
            case .clears: "checkmark.seal.fill"
            case .perfects: "star.fill"
            case .fevers: "bolt.fill"
            case .closeDodges: "wind"
            case .holds: "hand.tap.fill"
            case .bonusNotes: "gift.fill"
            case .fullCombos: "crown.fill"
            case .picks: "star.circle.fill"
            }
        }

        func count(in stats: PlayerStats) -> Int {
            switch self {
            case .plays: stats.plays
            case .clears: stats.clears
            case .perfects: stats.perfects
            case .fevers: stats.fevers
            case .closeDodges: stats.closeDodges
            case .holds: stats.holds
            case .bonusNotes: stats.bonusNotes
            case .fullCombos: stats.fullCombos
            case .picks: stats.picks
            }
        }
    }

    static let dailyCount = 3

    let kind: Kind
    let target: Int

    var id: Kind {
        kind
    }

    var title: String {
        switch kind {
        case .plays: "\(target)판 플레이"
        case .clears: "\(target)번 클리어"
        case .perfects: "Perfect \(target)개"
        case .fevers: "피버 \(target)번"
        case .closeDodges: "아슬아슬하게 \(target)번 피하기"
        case .holds: "길게 \(target)번 누르기"
        case .bonusNotes: "하트·방패·번개 \(target)개 치기"
        case .fullCombos: "풀콤보 \(target)번"
        case .picks: "오늘의 추천 곡 깨기"
        }
    }

    static func missions(on day: Int) -> [DailyMission] {
        var generator = SeededGenerator(seed: UInt64(day) &* 31)
        return Kind.allCases.shuffled(using: &generator).prefix(dailyCount).map { kind in
            DailyMission(kind: kind, target: kind.targets.randomElement(using: &generator) ?? kind.targets[0])
        }
    }
}

struct MissionStatus: Identifiable, Equatable, Sendable {
    let mission: DailyMission
    let count: Int

    var id: DailyMission.Kind {
        mission.kind
    }

    var isDone: Bool {
        count >= mission.target
    }

    var ratio: Double {
        Double(count) / Double(mission.target)
    }

    var nearText: String {
        "거의 다 된 미션 · \(mission.title) \(count.formatted())/\(mission.target.formatted())"
    }

    static let closeRatio = 0.6

    static func nearest(in missions: [MissionStatus]) -> MissionStatus? {
        missions.filter { !$0.isDone && $0.ratio >= closeRatio }.max { $0.ratio < $1.ratio }
    }

    static func progressText(for missions: [MissionStatus]) -> String {
        let done = missions.filter(\.isDone).count
        return done == missions.count ? "오늘의 미션을 모두 끝냈어요!" : "오늘의 미션 \(done)/\(missions.count)"
    }
}

struct DailyMissionStore {
    private struct Start: Codable {
        let day: Int
        let stats: PlayerStats
    }

    private static let key = "daily-missions"

    private let defaults: UserDefaults
    private let calendar: Calendar

    init(defaults: UserDefaults = .standard, calendar: Calendar = DailyChallenge.calendar) {
        self.defaults = defaults
        self.calendar = calendar
    }

    func begin(on date: Date, with stats: PlayerStats) {
        let day = DailyChallenge(date: date, calendar: calendar).day
        guard start?.day != day, let data = try? JSONEncoder().encode(Start(day: day, stats: stats)) else {
            return
        }
        defaults.set(data, forKey: Self.key)
    }

    func statuses(on date: Date, with stats: PlayerStats) -> [MissionStatus] {
        let day = DailyChallenge(date: date, calendar: calendar).day
        let base = start.flatMap { $0.day == day ? $0.stats : nil } ?? stats
        return DailyMission.missions(on: day).map { mission in
            let count = mission.kind.count(in: stats) - mission.kind.count(in: base)
            return MissionStatus(mission: mission, count: min(max(count, 0), mission.target))
        }
    }

    private var start: Start? {
        defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Start.self, from: $0) }
    }
}
