enum ShareStrip {
    static let length = 8
    static let untouched = "⬜"

    static func blocks(for judgements: [Judgement], progress: Double) -> String {
        guard !judgements.isEmpty else {
            return String(repeating: untouched, count: length)
        }
        let reached = min(max(Int((progress * Double(length)).rounded(.up)), 1), length, judgements.count)
        let parts = (0..<reached).map { index in
            let start = judgements.count * index / reached
            let end = judgements.count * (index + 1) / reached
            return block(for: judgements[start..<end])
        }
        let isFinished = progress >= 1
        let rest = isFinished ? 0 : length - reached
        return parts.joined() + String(repeating: untouched, count: rest)
    }

    static func dateText(for song: Song) -> String? {
        let prefix = "daily-"
        guard song.id.hasPrefix(prefix), let day = Int(song.id.dropFirst(prefix.count)) else {
            return nil
        }
        return "\(day / 100 % 100)월 \(day % 100)일"
    }

    private static func block(for judgements: ArraySlice<Judgement>) -> String {
        let earned = judgements.reduce(0.0) { $0 + ($1 == .perfect ? 1 : $1 == .good ? 0.6 : 0) }
        switch earned / Double(judgements.count) {
        case 0.95...: return "🟩"
        case 0.7...: return "🟨"
        default: return "🟥"
        }
    }
}
