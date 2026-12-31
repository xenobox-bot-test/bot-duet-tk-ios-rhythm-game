enum NewSongs {
    static let text = "새 곡"

    static func ids(plays: (Song) -> Int, clears: (Song) -> Int) -> Set<String> {
        let unplayed = Song.library.filter { plays($0) == 0 && clears($0) == 0 }
        return unplayed.count * 2 <= Song.library.count ? Set(unplayed.map(\.id)) : []
    }
}
