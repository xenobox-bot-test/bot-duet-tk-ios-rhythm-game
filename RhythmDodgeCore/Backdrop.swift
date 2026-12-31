import CoreGraphics
import Foundation

enum Backdrop: String, CaseIterable, Codable, Identifiable, Sendable {
    struct Tone: Equatable, Sendable {
        let hue: Double
        let saturation: Double
    }

    case automatic
    case season
    case stars
    case rain
    case snow
    case petals
    case leaves
    case fireflies
    case bubbles
    case embers
    case plain

    var id: Self { self }

    var title: String {
        switch self {
        case .automatic: "곡에 맞게"
        case .season: "계절에 맞게"
        case .stars: "별"
        case .rain: "비"
        case .snow: "눈"
        case .petals: "꽃잎"
        case .leaves: "단풍잎"
        case .fireflies: "반딧불"
        case .bubbles: "물방울"
        case .embers: "불티"
        case .plain: "없음"
        }
    }

    var count: Int {
        switch self {
        case .automatic, .season, .stars: 28
        case .rain: 36
        case .snow: 40
        case .petals: 22
        case .leaves: 18
        case .fireflies: 24
        case .bubbles: 20
        case .embers: 30
        case .plain: 0
        }
    }

    var speed: Double {
        switch self {
        case .rain: 6
        case .snow: 2
        case .petals: 2.5
        case .leaves: 2.2
        case .bubbles: 1.8
        case .embers: 3.5
        case .automatic, .season, .stars, .fireflies, .plain: 1
        }
    }

    var sway: Double {
        switch self {
        case .snow: 0.03
        case .petals: 0.06
        case .leaves: 0.09
        case .fireflies: 0.05
        case .bubbles: 0.02
        case .embers: 0.04
        case .automatic, .season, .stars, .rain, .plain: 0
        }
    }

    var rises: Bool {
        switch self {
        case .fireflies, .bubbles, .embers: true
        case .automatic, .season, .stars, .rain, .snow, .petals, .leaves, .plain: false
        }
    }

    var isHollow: Bool {
        self == .bubbles
    }

    var tone: Tone {
        switch self {
        case .petals: Tone(hue: 0.94, saturation: 0.35)
        case .leaves: Tone(hue: 0.06, saturation: 0.75)
        case .fireflies: Tone(hue: 0.17, saturation: 0.6)
        case .bubbles: Tone(hue: 0.52, saturation: 0.35)
        case .embers: Tone(hue: 0.07, saturation: 0.7)
        case .automatic, .season, .stars, .rain, .snow, .plain: Tone(hue: 0, saturation: 0)
        }
    }

    func turn(at fall: Double) -> Double {
        switch self {
        case .petals: 4 * .pi * fall
        case .leaves: 6 * .pi * fall
        default: 0
        }
    }

    func brightness(at fall: Double) -> Double {
        self == .fireflies ? 0.6 + 0.4 * sin(16 * .pi * fall) : 1
    }

    func resolved(
        for song: Song?,
        on date: Date = .now,
        calendar: Calendar = DailyChallenge.calendar
    ) -> Backdrop {
        switch self {
        case .automatic: song?.backdrop ?? .stars
        case .season: Self.seasonal(month: calendar.component(.month, from: date))
        default: self
        }
    }

    static func seasonal(month: Int) -> Backdrop {
        switch month {
        case 3...5: .petals
        case 6...8: .fireflies
        case 9...11: .leaves
        default: .snow
        }
    }

    func size(depth: Double) -> CGSize {
        switch self {
        case .automatic, .season, .stars, .plain: CGSize(width: 2 + 3 * depth, height: 2 + 3 * depth)
        case .rain: CGSize(width: 1.5, height: 8 + 16 * depth)
        case .snow: CGSize(width: 3 + 4 * depth, height: 3 + 4 * depth)
        case .petals: CGSize(width: 4 + 4 * depth, height: 7 + 7 * depth)
        case .leaves: CGSize(width: 6 + 5 * depth, height: 9 + 7 * depth)
        case .fireflies: CGSize(width: 3 + 3 * depth, height: 3 + 3 * depth)
        case .bubbles: CGSize(width: 8 + 14 * depth, height: 8 + 14 * depth)
        case .embers: CGSize(width: 2 + 2 * depth, height: 3 + 4 * depth)
        }
    }
}

extension Song {
    var backdrop: Backdrop {
        switch original?.id ?? id {
        case "summer-rain", "thunder": .rain
        case "carousel", "last-train", "cathedral", "snowy-night": .snow
        case "dawn-walk", "forest-run": .petals
        case "seaside", "red-wave": .bubbles
        case "fireworks", "market", "sunrise": .embers
        case "firefly": .fireflies
        default: .stars
        }
    }
}
