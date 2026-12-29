import Foundation

enum WeakCourse {
    static let idPrefix = "weak-"
    static let size = 3

    static func course(on difficulty: Difficulty, accuracy: (Song) -> Double?) -> Course? {
        let played = Song.library.compactMap { song in accuracy(song).map { (song: song, accuracy: $0) } }
        guard played.count >= size else {
            return nil
        }
        let songs = played.sorted { $0.accuracy < $1.accuracy }.prefix(size).map { $0.song }
        return Course(id: "\(idPrefix)\(difficulty.rawValue)", title: "약한 곡 코스", songIDs: songs.map(\.id))
    }
}
