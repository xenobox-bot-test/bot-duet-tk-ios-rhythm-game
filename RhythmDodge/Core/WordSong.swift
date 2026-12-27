import Foundation

enum WordSong {
    static let longestWord = 16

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
            id: "word-\(String(seed, radix: 16))",
            title: word,
            beatsPerMinute: Double(Int.random(in: 48...74, using: &generator) * 2),
            beatCount: 88,
            seed: generator.next(),
            mood: Bool.random(using: &generator) ? .bright : .dark,
            hue: Double.random(in: 0..<1, using: &generator)
        )
    }

    static func summary(of song: Song) -> String {
        let mood = song.mood == .bright ? "밝은 곡" : "어두운 곡"
        return "\(Int(song.beatsPerMinute)) BPM · \(mood)"
    }

    private static func hash(_ text: String) -> UInt64 {
        text.utf8.reduce(0xCBF2_9CE4_8422_2325) { ($0 ^ UInt64($1)) &* 0x100_0000_01B3 }
    }
}
