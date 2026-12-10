import SwiftUI

/// Shown when the app starts, after the static launch screen (`UILaunchScreen` in project.yml).
///
/// The loaf sits exactly where the launch screen shows it (same image, size and centre), so the
/// switch is seamless. Then the loaf gently "rises" (pulses) and the app name fades in.
struct SplashView: View {
    /// Size of the launch image: 600 px at @3x.
    static let logoSize: CGFloat = 200

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rising = false
    @State private var showTitle = false

    var body: some View {
        ZStack {
            Color("LaunchBackground")
            Image("LaunchLogo")
                .resizable()
                .frame(width: Self.logoSize, height: Self.logoSize)
                .scaleEffect(rising ? 1.06 : 1, anchor: .bottom)
                .overlay(alignment: .bottom) {
                    Text(verbatim: "Baking Bread")
                        .font(.system(size: 38, weight: .bold, design: .serif))
                        .foregroundStyle(Color(red: 0x5A / 255, green: 0x3A / 255, blue: 0x28 / 255))
                        .fixedSize()
                        .offset(y: 56)
                        .opacity(showTitle ? 1 : 0)
                        .offset(y: showTitle ? 0 : 12)
                }
        }
        .ignoresSafeArea()
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "Baking Bread"))
        .onAppear {
            withAnimation(.easeOut(duration: 0.5).delay(0.15)) { showTitle = true }
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) { rising = true }
        }
    }
}

#Preview {
    SplashView()
}
