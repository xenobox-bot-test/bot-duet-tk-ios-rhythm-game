import Foundation

enum Holiday: String, CaseIterable, Sendable {
    case newYear
    case childrensDay
    case hangulDay
    case halloween
    case christmas
    case newYearsEve

    static let confettiCount = 40

    init?(date: Date, calendar: Calendar = DailyChallenge.calendar) {
        let day = PlayCalendar.number(of: date, calendar: calendar) % 10_000
        guard let holiday = Self.allCases.first(where: { $0.days.contains(day) }) else {
            return nil
        }
        self = holiday
    }

    var days: ClosedRange<Int> {
        switch self {
        case .newYear: 101...103
        case .childrensDay: 505...505
        case .hangulDay: 1_009...1_009
        case .halloween: 1_031...1_031
        case .christmas: 1_224...1_225
        case .newYearsEve: 1_231...1_231
        }
    }

    var name: String {
        switch self {
        case .newYear: "새해"
        case .childrensDay: "어린이날"
        case .hangulDay: "한글날"
        case .halloween: "핼러윈"
        case .christmas: "크리스마스"
        case .newYearsEve: "올해의 마지막 날"
        }
    }

    var greeting: String {
        switch self {
        case .newYear: "새해 복 많이 받으세요! 올해도 신나게 달려요"
        case .childrensDay: "오늘은 어린이날! 마음껏 놀아요"
        case .hangulDay: "오늘은 한글날! 단어 곡을 만들어 볼까요?"
        case .halloween: "핼러윈이에요. 장애물에 놀라지 마세요!"
        case .christmas: "메리 크리스마스! 즐거운 하루 보내세요"
        case .newYearsEve: "올해의 마지막 날이에요. 한 곡 하고 마무리할까요?"
        }
    }

    var clearText: String {
        switch self {
        case .newYear: "새해를 기분 좋게 시작했어요!"
        case .childrensDay: "어린이날 기념 클리어!"
        case .hangulDay: "한글날 기념 클리어!"
        case .halloween: "핼러윈 기념 클리어!"
        case .christmas: "크리스마스 기념 클리어!"
        case .newYearsEve: "올해를 멋지게 마무리했어요!"
        }
    }

    var icon: String {
        switch self {
        case .newYear: "sunrise.fill"
        case .childrensDay: "balloon.fill"
        case .hangulDay: "character.book.closed.fill"
        case .halloween: "moon.stars.fill"
        case .christmas: "gift.fill"
        case .newYearsEve: "party.popper.fill"
        }
    }
}
