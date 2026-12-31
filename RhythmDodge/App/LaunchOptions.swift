import Foundation

enum LaunchOptions {
    static let demoSong = Song(id: "demo", title: "데모", beatsPerMinute: 110, beatCount: 20, seed: 11)

    static var autoPlays: Bool {
        isEnabled("RHYTHM_AUTOPLAY")
    }

    static var showsPractice: Bool {
        isEnabled("RHYTHM_PRACTICE")
    }

    static var skipsAnimations: Bool {
        isEnabled("RHYTHM_FAST")
    }

    private static func isEnabled(_ name: String) -> Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment[name] == "1"
        #else
        false
        #endif
    }
}
