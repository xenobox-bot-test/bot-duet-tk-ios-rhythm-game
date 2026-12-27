enum Lane: Int, CaseIterable, Codable, Sendable {
    case left
    case center
    case right

    var title: String {
        switch self {
        case .left: "왼쪽"
        case .center: "가운데"
        case .right: "오른쪽"
        }
    }

    func moved(by offset: Int) -> Lane {
        let highest = Lane.allCases.count - 1
        let target = min(max(rawValue + offset, 0), highest)
        return Lane(rawValue: target) ?? self
    }
}

extension Lane {
    var mirrored: Lane {
        switch self {
        case .left: .right
        case .center: .center
        case .right: .left
        }
    }
}
