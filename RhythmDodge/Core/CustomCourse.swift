import Foundation

enum CustomCourse {
    static let defaultTitle = "나만의 코스"
    static let longestTitle = 12
    static let idPrefix = "custom-"
    static let sizes = 3...7

    static func title(from name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(longestTitle)
        return trimmed.isEmpty ? defaultTitle : String(trimmed)
    }

    static func course(with songIDs: [String], name: String = "") -> Course? {
        let known = songIDs.filter { id in Song.library.contains { $0.id == id } }
        guard sizes.contains(known.count), Set(known).count == known.count else {
            return nil
        }
        return Course(id: idPrefix + known.joined(separator: "+"), title: title(from: name), songIDs: known)
    }

    static func toggling(_ songID: String, in songIDs: [String]) -> [String] {
        if songIDs.contains(songID) {
            return songIDs.filter { $0 != songID }
        }
        return songIDs.count < sizes.upperBound ? songIDs + [songID] : songIDs
    }

    static func guideText(for songIDs: [String]) -> String {
        guard let picked = course(with: songIDs) else {
            return "\(max(sizes.lowerBound - songIDs.count, 1))곡 더 골라 주세요"
        }
        let left = sizes.upperBound - songIDs.count
        return left > 0 ? "\(picked.lengthText) · \(left)곡 더 고를 수 있어요" : "\(picked.lengthText) · 모두 골랐어요"
    }
}
