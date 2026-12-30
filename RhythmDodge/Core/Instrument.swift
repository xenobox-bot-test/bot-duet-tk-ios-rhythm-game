import Foundation

enum Instrument: String, CaseIterable, Codable, Identifiable, Sendable {
    case synth
    case musicBox
    case organ
    case guitar

    var id: Self { self }

    var title: String {
        switch self {
        case .synth: "신시사이저"
        case .musicBox: "오르골"
        case .organ: "오르간"
        case .guitar: "기타"
        }
    }

    func sample(frequency: Double, at time: TimeInterval, duration: TimeInterval) -> Double {
        let phase = 2 * .pi * frequency * time
        switch self {
        case .synth:
            let wave = sin(phase) + 0.25 * sin(3 * phase)
            return wave * min(time * 200, 1) * exp(-time * 7) * 0.13
        case .musicBox:
            let wave = sin(2 * phase) + 0.35 * sin(6 * phase) * exp(-time * 20)
            return wave * min(time * 400, 1) * exp(-time * 5) * 0.095
        case .organ:
            let wave = sin(phase) + 0.5 * sin(2 * phase) + 0.25 * sin(3 * phase)
            return wave * min(time * 60, 1, max(duration - time, 0) * 30) * 0.05
        case .guitar:
            let wave = (1...4).reduce(0.0) { sum, part in
                let order = Double(part)
                return sum + sin(order * phase) / order * exp(-time * 4 * order)
            }
            return wave * min(time * 400, 1) * 0.075
        }
    }
}
