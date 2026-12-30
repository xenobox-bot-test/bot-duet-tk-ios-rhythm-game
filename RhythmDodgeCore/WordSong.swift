import Foundation

enum WordSong {
    static let idPrefix = "word-"
    static let longestWord = 16
    static let recentLimit = 5

    static func normalized(_ text: String) -> String {
        let words = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return String(words.prefix(longestWord)).precomposedStringWithCanonicalMapping
    }

    static func song(for text: String) -> Song? {
        let word = normalized(text)
        guard !word.isEmpty else {
            return nil
        }
        let seed = hash(word.lowercased())
        var generator = SeededGenerator(seed: seed)
        return Song(
            id: "\(idPrefix)\(String(seed, radix: 16))",
            title: word,
            beatsPerMinute: Double(Int.random(in: 48...74, using: &generator) * 2),
            beatCount: 88,
            seed: generator.next(),
            mood: Bool.random(using: &generator) ? .bright : .dark,
            hue: Double.random(in: 0..<1, using: &generator),
            instrument: Instrument.allCases.randomElement(using: &generator) ?? .synth
        )
    }

    static func summary(of song: Song) -> String {
        let mood = song.mood == .bright ? "밝은 곡" : "어두운 곡"
        return "\(Int(song.beatsPerMinute)) BPM · \(mood)"
    }

    static func adding(_ word: String, to recent: [String]) -> [String] {
        Array(([word] + recent.filter { $0.lowercased() != word.lowercased() }).prefix(recentLimit))
    }

    static func invitation(for song: Song) -> String? {
        song.id.hasPrefix(idPrefix) ? "\"\(song.title)\"로 만든 곡이에요. 같은 말을 넣으면 같은 곡으로 겨룰 수 있어요!" : nil
    }

    private static func hash(_ text: String) -> UInt64 {
        text.utf8.reduce(0xCBF2_9CE4_8422_2325) { ($0 ^ UInt64($1)) &* 0x100_0000_01B3 }
    }
}
