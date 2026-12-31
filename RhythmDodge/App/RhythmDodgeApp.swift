import SwiftUI
import UIKit

@main
struct RhythmDodgeApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    init() {
        if LaunchOptions.skipsAnimations {
            UIView.setAnimationsEnabled(false)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
