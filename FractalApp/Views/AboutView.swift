import SwiftUI

/// About tab — app card, how-to, developer attribution, privacy note, version.
/// Tertiary Infotech house style (via the `ios-feedback-about` skill).
struct AboutView: View {
    private let developerURL = URL(string: "https://www.tertiaryinfotech.com")!

    private var versionString: String {
        let i = Bundle.main.infoDictionary
        let s = i?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = i?["CFBundleVersion"] as? String ?? "1"
        return "\(s) (\(b))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // App card
                    VStack(spacing: 10) {
                        Image(systemName: "circle.hexagongrid.fill")
                            .font(.system(size: 52))
                            .foregroundStyle(LinearGradient(
                                colors: [.pink, .purple, .cyan],
                                startPoint: .topLeading, endPoint: .bottomTrailing))
                        Text(Constants.appName).font(.title2.bold())
                        Text("Generate infinite, colourful fractal wallpapers and watch each one form in real time — every frame computed on your device with Metal.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(20)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    cardSection("HOW TO USE") {
                        row("textformat.abc", "Type a seed", "Any word or number deterministically generates a unique fractal.")
                        Divider()
                        row("waveform.path.ecg", "Watch it form", "Each fractal is simulated into existence iteration-by-iteration, live on your device.")
                        Divider()
                        row("slider.horizontal.3", "Adjust", "Switch fractal type, pick a palette, and fine-tune detail & colour.")
                        Divider()
                        row("square.and.arrow.down", "Save & share", "Export high-resolution wallpapers to Photos or share anywhere.")
                    }

                    cardSection("DEVELOPER") {
                        Label("Tertiary Infotech Academy Pte Ltd", systemImage: "building.2.fill")
                            .padding(.vertical, 14)
                        Divider()
                        Link(destination: developerURL) {
                            Label("tertiaryinfotech.com", systemImage: "globe")
                        }
                        .padding(.vertical, 14)
                    }

                    cardSection("PRIVACY") {
                        Text("Everything runs on-device with Metal. No account, no network, no tracking. Photo access is requested only when you save an image.")
                            .font(.footnote).foregroundStyle(.secondary)
                            .padding(.vertical, 12)
                    }

                    HStack {
                        Text("Version")
                        Spacer()
                        Text(versionString).foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 4)
                }
                .padding(22)
            }
            .navigationTitle("About")
        }
    }

    // MARK: Building blocks

    private func cardSection<Content: View>(_ label: String,
                                            @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 0) { content() }
                .padding(.horizontal, 16)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func row(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
    }
}

#Preview {
    AboutView().preferredColorScheme(.dark)
}
