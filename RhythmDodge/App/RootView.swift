import SwiftUI

struct RootView: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 12) {
                Text("Rhythm Dodge")
                    .font(.largeTitle.bold())
                Text("박자에 맞춰 치고, 장애물은 피하세요")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(.white)
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    RootView()
}
