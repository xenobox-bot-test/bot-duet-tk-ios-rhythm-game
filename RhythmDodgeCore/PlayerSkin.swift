import CoreGraphics
import Foundation

struct PlayerProgress: Equatable, Sendable {
    var clears = 0
    var topRanks = 0
    var bestStreak = 0
}

enum PlayerSkin: String, CaseIterable, Identifiable, Sendable {
    case arrow
    case diamond
    case bolt
    case star
    case heart
    case crown
    case moon
    case cat
    case rocket
    case fish
    case butterfly
    case snowman
    case rabbit
    case cloud

    var id: String { rawValue }

    var title: String {
        switch self {
        case .arrow: "화살"
        case .diamond: "다이아"
        case .bolt: "번개"
        case .star: "별"
        case .heart: "하트"
        case .crown: "왕관"
        case .moon: "달"
        case .cat: "고양이"
        case .rocket: "로켓"
        case .fish: "물고기"
        case .butterfly: "나비"
        case .snowman: "눈사람"
        case .rabbit: "토끼"
        case .cloud: "구름"
        }
    }

    var requirement: String {
        switch self {
        case .arrow: "처음부터 사용 가능"
        case .diamond: "곡 1번 클리어"
        case .bolt: "S등급 1번"
        case .star: "오늘의 도전 3일 연속"
        case .heart: "곡 20번 클리어"
        case .crown: "S등급 10번"
        case .moon: "오늘의 도전 7일 연속"
        case .cat: "곡 50번 클리어"
        case .rocket: "S등급 30번"
        case .fish: "오늘의 도전 14일 연속"
        case .butterfly: "곡 100번 클리어"
        case .snowman: "S등급 60번"
        case .rabbit: "오늘의 도전 21일 연속"
        case .cloud: "곡 150번 클리어"
        }
    }

    var target: Int {
        switch self {
        case .arrow: 0
        case .diamond, .bolt: 1
        case .star: 3
        case .heart: 20
        case .crown: 10
        case .moon: 7
        case .cat: 50
        case .rocket: 30
        case .fish: 14
        case .butterfly: 100
        case .snowman: 60
        case .rabbit: 21
        case .cloud: 150
        }
    }

    func count(in progress: PlayerProgress) -> Int {
        let count = switch self {
        case .arrow: 0
        case .diamond, .heart, .cat, .butterfly, .cloud: progress.clears
        case .bolt, .crown, .rocket, .snowman: progress.topRanks
        case .star, .moon, .fish, .rabbit: progress.bestStreak
        }
        return min(count, target)
    }

    func isUnlocked(by progress: PlayerProgress) -> Bool {
        count(in: progress) >= target
    }

    var path: CGPath {
        let path = CGMutablePath()
        path.addLines(between: points)
        path.closeSubpath()
        return path
    }

    private var points: [CGPoint] {
        switch self {
        case .arrow:
            [CGPoint(x: 0, y: 22), CGPoint(x: 20, y: -18), CGPoint(x: 0, y: -8), CGPoint(x: -20, y: -18)]
        case .diamond:
            [CGPoint(x: 0, y: 24), CGPoint(x: 17, y: 0), CGPoint(x: 0, y: -22), CGPoint(x: -17, y: 0)]
        case .bolt:
            [
                CGPoint(x: 7, y: 24), CGPoint(x: -14, y: -3), CGPoint(x: -2, y: -3),
                CGPoint(x: -7, y: -23), CGPoint(x: 14, y: 5), CGPoint(x: 2, y: 5)
            ]
        case .star:
            (0..<10).map { index in
                let radius: CGFloat = index.isMultiple(of: 2) ? 24 : 11
                let angle = CGFloat.pi / 2 + CGFloat(index) * .pi / 5
                return CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)
            }
        case .heart:
            (0..<32).map { index in
                let angle = CGFloat(index) * .pi / 16
                let x = 16 * pow(sin(angle), 3)
                let y = 13 * cos(angle) - 5 * cos(2 * angle) - 2 * cos(3 * angle) - cos(4 * angle)
                return CGPoint(x: x * 1.4, y: y * 1.4 + 3)
            }
        case .crown:
            [
                CGPoint(x: -20, y: -16), CGPoint(x: -23, y: 14), CGPoint(x: -10, y: 2), CGPoint(x: 0, y: 21),
                CGPoint(x: 10, y: 2), CGPoint(x: 23, y: 14), CGPoint(x: 20, y: -16)
            ]
        case .moon:
            Self.arc(center: 5, radius: 23, from: 60, to: 300) + Self.arc(center: 19, radius: 20, from: 263, to: 97)
        case .cat:
            [
                CGPoint(x: -17, y: 22), CGPoint(x: -7, y: 11), CGPoint(x: 7, y: 11), CGPoint(x: 17, y: 22),
                CGPoint(x: 20, y: 2), CGPoint(x: 16, y: -12), CGPoint(x: 7, y: -20), CGPoint(x: -7, y: -20),
                CGPoint(x: -16, y: -12), CGPoint(x: -20, y: 2)
            ]
        case .rocket:
            [
                CGPoint(x: 0, y: 25), CGPoint(x: 8, y: 12), CGPoint(x: 8, y: -5), CGPoint(x: 18, y: -18),
                CGPoint(x: 7, y: -14), CGPoint(x: 4, y: -23), CGPoint(x: -4, y: -23), CGPoint(x: -7, y: -14),
                CGPoint(x: -18, y: -18), CGPoint(x: -8, y: -5), CGPoint(x: -8, y: 12)
            ]
        case .fish:
            [
                CGPoint(x: 0, y: 24), CGPoint(x: 10, y: 14), CGPoint(x: 14, y: 2), CGPoint(x: 4, y: -12),
                CGPoint(x: 14, y: -24), CGPoint(x: 0, y: -18), CGPoint(x: -14, y: -24), CGPoint(x: -4, y: -12),
                CGPoint(x: -14, y: 2), CGPoint(x: -10, y: 14)
            ]
        case .butterfly:
            [
                CGPoint(x: 0, y: 10), CGPoint(x: 8, y: 20), CGPoint(x: 21, y: 21), CGPoint(x: 24, y: 9),
                CGPoint(x: 12, y: 0), CGPoint(x: 18, y: -10), CGPoint(x: 12, y: -20), CGPoint(x: 3, y: -12),
                CGPoint(x: 0, y: -17), CGPoint(x: -3, y: -12), CGPoint(x: -12, y: -20), CGPoint(x: -18, y: -10),
                CGPoint(x: -12, y: 0), CGPoint(x: -24, y: 9), CGPoint(x: -21, y: 21), CGPoint(x: -8, y: 20)
            ]
        case .snowman:
            Self.arc(height: 12, radius: 10, from: -49, to: 229) + Self.arc(height: -9, radius: 15, from: 116, to: 424)
        case .rabbit:
            [
                CGPoint(x: -14, y: 22), CGPoint(x: -9, y: 25), CGPoint(x: -5, y: 18), CGPoint(x: -4, y: 6),
                CGPoint(x: 4, y: 6), CGPoint(x: 5, y: 18), CGPoint(x: 9, y: 25), CGPoint(x: 14, y: 22),
                CGPoint(x: 13, y: 6), CGPoint(x: 17, y: -4), CGPoint(x: 15, y: -14), CGPoint(x: 7, y: -21),
                CGPoint(x: -7, y: -21), CGPoint(x: -15, y: -14), CGPoint(x: -17, y: -4), CGPoint(x: -13, y: 6)
            ]
        case .cloud:
            Self.cloudPoints
        }
    }

    private static var cloudPoints: [CGPoint] {
        let right = arc(center: 15, height: -6, radius: 9, from: -90, to: 84)
        let top = arc(center: 2, height: 4, radius: 14, from: -4, to: 177)
        let left = arc(center: -14, height: -5, radius: 10, from: 78, to: 270)
        return right + top + left
    }

    private static func arc(center: CGFloat = 0, height: CGFloat = 0, radius: CGFloat, from start: CGFloat, to end: CGFloat) -> [CGPoint] {
        let steps = 16
        return (0...steps).map { index in
            let degrees = start + (end - start) * CGFloat(index) / CGFloat(steps)
            let angle = degrees * .pi / 180
            return CGPoint(x: center + cos(angle) * radius, y: height + sin(angle) * radius)
        }
    }
}

struct PlayerProgressStore {
    private static let clearsKey = "progress.clears"
    private static let topRanksKey = "progress.top-ranks"
    private static let streakKey = "progress.best-streak"
    private static let skinKey = "progress.skin"
    private static let tintKey = "progress.tint"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> PlayerProgress {
        PlayerProgress(
            clears: defaults.integer(forKey: Self.clearsKey),
            topRanks: defaults.integer(forKey: Self.topRanksKey),
            bestStreak: defaults.integer(forKey: Self.streakKey)
        )
    }

    func save(_ progress: PlayerProgress) {
        defaults.set(progress.clears, forKey: Self.clearsKey)
        defaults.set(progress.topRanks, forKey: Self.topRanksKey)
        defaults.set(progress.bestStreak, forKey: Self.streakKey)
    }

    func loadSkin() -> PlayerSkin {
        let saved = defaults.string(forKey: Self.skinKey).flatMap(PlayerSkin.init(rawValue:)) ?? .arrow
        return saved.isUnlocked(by: load()) ? saved : .arrow
    }

    func loadTint() -> PlayerTint {
        defaults.string(forKey: Self.tintKey).flatMap(PlayerTint.init(rawValue:)) ?? .white
    }

    func save(_ tint: PlayerTint) {
        defaults.set(tint.rawValue, forKey: Self.tintKey)
    }

    func save(_ skin: PlayerSkin) {
        defaults.set(skin.rawValue, forKey: Self.skinKey)
    }
}
