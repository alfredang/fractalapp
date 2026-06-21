import SwiftUI

/// Root of the app: the fractal canvas, plus Settings, Feedback and About tabs,
/// in the Tertiary Infotech house style (added via the `ios-feedback-about` skill).
struct MainTabView: View {
    /// One shared view model so the Settings tab tunes the live simulation on Create.
    @State private var vm = FractalViewModel()

    var body: some View {
        TabView {
            HomeView(vm: vm)
                .tabItem { Label("Create", systemImage: "circle.hexagongrid.fill") }
            SettingsView(vm: vm)
                .tabItem { Label("Settings", systemImage: "slider.horizontal.3") }
            FeedbackView()
                .tabItem { Label("Feedback", systemImage: "bubble.left.and.bubble.right.fill") }
            AboutView()
                .tabItem { Label("About", systemImage: "info.circle.fill") }
        }
        .tint(Theme.accent)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    MainTabView()
}
