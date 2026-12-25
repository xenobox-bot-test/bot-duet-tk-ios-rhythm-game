import Foundation

enum LaunchOptions {
    static let demoSong = Song(id: "demo", title: "데모", beatsPerMinute: 110, beatCount: 20, seed: 11)

    static var autoPlays: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["RHYTHM_AUTOPLAY"] == "1"
        #else
        false
        #endif
    }
}
