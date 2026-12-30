import Foundation

enum TimeCourse {
    static let idPrefix = "minutes-"
    static let choices = [3, 5, 10]

    static func course(minutes: Int, recent: [String], seed: UInt64) -> Course {
        var generator = SeededGenerator(seed: seed)
        let shuffled = Song.library.shuffled(using: &generator)
        let fresh = shuffled.filter { !recent.contains($0.id) }
        let played = shuffled.filter { recent.contains($0.id) }
        let target = Double(minutes * 60)
        let isEnough = fresh.reduce(0) { $0 + $1.length } >= target
        var songs: [Song] = []
        var total = 0.0
        for song in fresh + (isEnough ? [] : played) where abs(total + song.length - target) < abs(total - target) {
            songs.append(song)
            total += song.length
        }
        songs.sort { $0.beatsPerMinute < $1.beatsPerMinute }
        return Course(id: "\(idPrefix)\(minutes)", title: "\(minutes)분 코스", songIDs: songs.map(\.id))
    }
}
