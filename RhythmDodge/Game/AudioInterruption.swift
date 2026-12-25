import AVFoundation

enum AudioInterruption: CaseIterable, Sendable {
    case taken
    case deviceRemoved
    case engineReset

    var notification: Notification.Name {
        switch self {
        case .taken: AVAudioSession.interruptionNotification
        case .deviceRemoved: AVAudioSession.routeChangeNotification
        case .engineReset: .AVAudioEngineConfigurationChange
        }
    }

    func matches(_ userInfo: [AnyHashable: Any]?) -> Bool {
        switch self {
        case .taken:
            let type = userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            return type == AVAudioSession.InterruptionType.began.rawValue
        case .deviceRemoved:
            let reason = userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            return reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue
        case .engineReset:
            return true
        }
    }
}

@MainActor
final class AudioInterruptionWatcher {
    private var tokens: [NSObjectProtocol] = []

    func start(for engine: AVAudioEngine?, onInterruption: @escaping @MainActor (AudioInterruption) -> Void) {
        stop()
        tokens = AudioInterruption.allCases.map { interruption in
            NotificationCenter.default.addObserver(
                forName: interruption.notification,
                object: interruption == .engineReset ? engine : nil,
                queue: nil
            ) { notification in
                guard interruption.matches(notification.userInfo) else {
                    return
                }
                Task { @MainActor in
                    onInterruption(interruption)
                }
            }
        }
    }

    func stop() {
        tokens.forEach { NotificationCenter.default.removeObserver($0) }
        tokens = []
    }
}
