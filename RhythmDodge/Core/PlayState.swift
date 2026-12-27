import Foundation

struct PlayState: Equatable, Sendable {
    enum Phase: Equatable, Sendable {
        case ready
        case running
        case paused
        case resuming(until: TimeInterval)
        case finished
    }

    static let resumeDelay: TimeInterval = 3

    private(set) var phase = Phase.ready

    var acceptsInput: Bool {
        phase == .running
    }

    var keepsScreenOn: Bool {
        phase != .paused && phase != .finished
    }

    mutating func start() -> Bool {
        move(to: .running, if: phase == .ready)
    }

    mutating func pause() -> Bool {
        switch phase {
        case .running, .resuming:
            return move(to: .paused, if: true)
        case .ready, .paused, .finished:
            return false
        }
    }

    mutating func resume(at now: TimeInterval) -> Bool {
        move(to: .resuming(until: now + Self.resumeDelay), if: phase == .paused)
    }

    mutating func completeResume(at now: TimeInterval) -> Bool {
        guard case .resuming(let end) = phase else {
            return false
        }
        return move(to: .running, if: now >= end)
    }

    mutating func finish() -> Bool {
        move(to: .finished, if: phase == .running)
    }

    func countdown(at now: TimeInterval) -> Int? {
        guard case .resuming(let end) = phase else {
            return nil
        }
        return max(Int((end - now).rounded(.up)), 1)
    }

    private mutating func move(to next: Phase, if allowed: Bool) -> Bool {
        guard allowed else {
            return false
        }
        phase = next
        return true
    }
}
