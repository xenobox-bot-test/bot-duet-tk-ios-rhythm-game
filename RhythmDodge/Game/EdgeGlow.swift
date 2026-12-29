import SwiftUI

struct EdgeGlow: View {
    let isVisible: Bool
    let color: Color
    @State private var pulses = false
    @Environment(\.accessibilityReduceMotion) private var systemReducesMotion
    @Environment(\.calmsMotion) private var calmsMotion

    private var reduceMotion: Bool {
        systemReducesMotion || calmsMotion
    }

    var body: some View {
        ZStack {
            if isVisible {
                Rectangle()
                    .strokeBorder(color, lineWidth: 36)
                    .blur(radius: 28)
                    .opacity(pulses ? 0.35 : 0.75)
                    .transition(.opacity)
                    .onAppear {
                        guard !reduceMotion else {
                            return
                        }
                        withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                            pulses = true
                        }
                    }
                    .onDisappear {
                        pulses = false
                    }
            }
        }
        .animation(.easeOut(duration: 0.25), value: isVisible)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
