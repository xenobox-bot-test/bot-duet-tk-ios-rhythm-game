enum CustomCourse {
    static let idPrefix = "custom-"
    static let sizes = 3...5

    static func course(with songIDs: [String]) -> Course? {
        let known = songIDs.filter { id in Song.library.contains { $0.id == id } }
        guard sizes.contains(known.count), Set(known).count == known.count else {
            return nil
        }
        return Course(id: idPrefix + known.joined(separator: "+"), title: "나만의 코스", songIDs: known)
    }

    static func toggling(_ songID: String, in songIDs: [String]) -> [String] {
        if songIDs.contains(songID) {
            return songIDs.filter { $0 != songID }
        }
        return songIDs.count < sizes.upperBound ? songIDs + [songID] : songIDs
    }

    static func guideText(for count: Int) -> String {
        if count < sizes.lowerBound {
            return "\(sizes.lowerBound - count)곡 더 골라 주세요"
        }
        return count < sizes.upperBound ? "\(count)곡 · \(sizes.upperBound - count)곡 더 고를 수 있어요" : "\(count)곡을 모두 골랐어요"
    }
}
