import SwiftUI

/// Shown after a wallpaper is saved to Photos. iOS doesn't let an app set the
/// wallpaper directly, so we save it full-screen and guide the user the rest of
/// the way (with a shortcut into the Photos app).
struct WallpaperGuideView: View {
    let openPhotos: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.green)
                .padding(.top, 28)

            Text("Saved to Photos")
                .font(.title2.bold())
            Text("Your wallpaper was saved at full screen resolution. To set it:")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: 14) {
                step(1, "Open the Photos app and pick the fractal you just saved.")
                step(2, "Tap the Share button, then “Use as Wallpaper”.")
                step(3, "Adjust and tap “Set”. Done!")
            }
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            Button {
                openPhotos(); dismiss()
            } label: {
                Label("Open Photos", systemImage: "photo.stack.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 14))
            .tint(Theme.accent)

            Button("Done") { dismiss() }
                .font(.subheadline)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 22)
        .preferredColorScheme(.dark)
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(n)")
                .font(.subheadline.bold())
                .frame(width: 26, height: 26)
                .background(Theme.accent, in: Circle())
                .foregroundStyle(.white)
            Text(text).font(.subheadline)
            Spacer(minLength: 0)
        }
    }
}

#Preview {
    WallpaperGuideView(openPhotos: {})
}
