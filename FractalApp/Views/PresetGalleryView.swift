import SwiftUI

/// A grid of curated presets, each rendered as a live thumbnail.
struct PresetGalleryView: View {
    @Bindable var vm: FractalViewModel
    @Environment(\.dismiss) private var dismiss

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(FractalPreset.all) { preset in
                        Button {
                            vm.apply(preset: preset)
                            dismiss()
                        } label: {
                            PresetThumbnail(renderer: vm.renderer, preset: preset)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .navigationTitle("Gallery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

/// Renders a single preset once into an image for display in the grid.
private struct PresetThumbnail: View {
    let renderer: FractalRenderer?
    let preset: FractalPreset
    @State private var image: UIImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    LinearGradient(colors: preset.parameters.palette.swatch,
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
            }
            .frame(height: 150)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.white.opacity(0.12)))

            Text(preset.name).font(.subheadline.weight(.semibold))
            Text(preset.parameters.type.title)
                .font(.caption).foregroundStyle(.secondary)
        }
        .task(id: preset.id) {
            guard image == nil, let renderer else { return }
            let saved = renderer.parameters
            renderer.parameters = preset.parameters
            let cg = renderer.renderImage(width: 400, height: 400)
            renderer.parameters = saved
            if let cg { image = UIImage(cgImage: cg) }
        }
    }
}
