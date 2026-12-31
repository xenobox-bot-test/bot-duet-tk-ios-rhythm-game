import Foundation

enum NewGround {
    static let text = "여기부터는 처음이에요!"

    static func isEntered(
        from old: TimeInterval,
        to new: TimeInterval,
        reachedBefore: Double?,
        duration: TimeInterval
    ) -> Bool {
        guard let reachedBefore, duration > 0 else {
            return false
        }
        let start = (reachedBefore + 0.01) * duration
        return start < duration && old < start && start <= new
    }
}
