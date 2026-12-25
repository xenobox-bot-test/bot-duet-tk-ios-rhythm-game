enum Lane: Int, CaseIterable, Codable, Sendable {
    case left
    case center
    case right

    func moved(by offset: Int) -> Lane {
        let highest = Lane.allCases.count - 1
        let target = min(max(rawValue + offset, 0), highest)
        return Lane(rawValue: target) ?? self
    }
}
