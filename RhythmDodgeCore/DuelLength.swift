enum DuelLength: Int, CaseIterable, Identifiable, Sendable {
    case one = 1
    case two
    case three

    var id: Self { self }

    var wins: Int {
        rawValue
    }

    var title: String {
        switch self {
        case .one: "단판"
        case .two: "3판 2승"
        case .three: "5판 3승"
        }
    }

    var winsText: String {
        switch self {
        case .one: "한 번"
        case .two: "두 번"
        case .three: "세 번"
        }
    }
}
