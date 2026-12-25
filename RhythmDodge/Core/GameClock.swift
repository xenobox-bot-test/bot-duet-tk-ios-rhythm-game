import Foundation

struct GameClock: Sendable {
    private var origin: TimeInterval?
    private var pausedAt: TimeInterval?

    var isStarted: Bool {
        origin != nil
    }

    var isPaused: Bool {
        pausedAt != nil
    }

    mutating func start(at now: TimeInterval) {
        origin = now
        pausedAt = nil
    }

    mutating func pause(at now: TimeInterval) {
        guard isStarted, !isPaused else {
            return
        }
        pausedAt = now
    }

    mutating func resume(at now: TimeInterval) {
        guard let origin, let pausedAt else {
            return
        }
        self.origin = origin + max(now - pausedAt, 0)
        self.pausedAt = nil
    }

    func elapsed(at now: TimeInterval) -> TimeInterval {
        guard let origin else {
            return 0
        }
        return max((pausedAt ?? now) - origin, 0)
    }
}
