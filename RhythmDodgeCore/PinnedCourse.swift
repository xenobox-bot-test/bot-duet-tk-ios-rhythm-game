import Foundation

enum PinnedCourse {
    static let idPrefix = "pinned-"
    static let sizes = 2...7

    static func course(of pinned: Set<String>) -> Course? {
        let songs = Song.library
            .filter { pinned.contains($0.id) }
            .sorted { $0.beatsPerMinute < $1.beatsPerMinute }
            .prefix(sizes.upperBound)
        guard songs.count >= sizes.lowerBound else {
            return nil
        }
        return Course(id: "\(idPrefix)songs", title: "고정한 곡 코스", songIDs: songs.map(\.id))
    }
}
