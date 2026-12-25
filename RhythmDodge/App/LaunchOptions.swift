import Foundation

enum LaunchOptions {
    static var autoPlays: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["RHYTHM_AUTOPLAY"] == "1"
        #else
        false
        #endif
    }
}
