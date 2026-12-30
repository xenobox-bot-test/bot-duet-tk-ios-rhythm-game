import Foundation

enum SongMemo {
    static let longest = 40

    static func cleaned(_ text: String) -> String? {
        let words = text.split(whereSeparator: \.isWhitespace).joined(separator: " ").prefix(longest)
        return words.isEmpty ? nil : String(words)
    }
}
