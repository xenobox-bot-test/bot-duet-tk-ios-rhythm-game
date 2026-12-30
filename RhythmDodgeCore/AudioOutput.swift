import AVFoundation

enum AudioOutput: String, Codable, Sendable {
    case phone
    case wireless

    static let wirelessPorts: Set<AVAudioSession.Port> = [
        .bluetoothA2DP, .bluetoothLE, .bluetoothHFP, .airPlay, .carAudio
    ]

    init(ports: [AVAudioSession.Port]) {
        self = ports.contains(where: Self.wirelessPorts.contains) ? .wireless : .phone
    }

    static var current: AudioOutput {
        AudioOutput(ports: AVAudioSession.sharedInstance().currentRoute.outputs.map(\.portType))
    }

    var title: String {
        switch self {
        case .phone: "휴대폰·유선"
        case .wireless: "무선 이어폰·스피커"
        }
    }
}
