import SwiftUI

/// The parameter editor presented as a bottom sheet. Lets the user pick the
/// fractal family, palette, seed point, detail, and colour tuning. Simulation
/// pacing lives in the Settings tab.
struct ControlsView: View {
    @Bindable var vm: FractalViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    // Visual, one-tap type chooser — clearer than a dropdown menu.
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(FractalType.allCases) { t in
                                typeChip(t)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowInsets(EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12))
                    Text(vm.parameters.type.blurb)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Fractal type")
                }

                Section("Palette") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 10)], spacing: 10) {
                        ForEach(ColorPalette.allCases) { pal in
                            Button {
                                vm.parameters.palette = pal
                                Haptics.tap()
                            } label: {
                                PaletteSwatch(palette: pal, selected: vm.parameters.palette == pal)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                if vm.parameters.type.usesSeedPoint {
                    Section {
                        labeledSlider("Real part", value: $vm.parameters.seedX, in: -1.2...1.2)
                        labeledSlider("Imaginary part", value: $vm.parameters.seedY, in: -1.2...1.2)
                    } header: {
                        Text("Seed point (c)")
                    } footer: {
                        Text("Shifts the seed that shapes a \(vm.parameters.type.title) set. Or just type a word on the Create screen to generate one.")
                    }
                }

                Section("Detail") {
                    HStack {
                        Text("Iterations")
                        Spacer()
                        Text("\(vm.parameters.iterations)").foregroundStyle(.secondary)
                    }
                    Slider(value: Binding(
                        get: { Double(vm.parameters.iterations) },
                        set: { vm.parameters.iterations = Int($0) }), in: 60...700, step: 10)
                }

                Section("Colour") {
                    labeledSlider("Hue shift", value: $vm.parameters.colorShift, in: 0...1)
                    labeledSlider("Density", value: $vm.parameters.colorDensity, in: 0.2...4)
                    labeledSlider("Interior glow", value: $vm.parameters.interior, in: 0...1)
                }

                Section {
                    Button {
                        vm.resetView()
                    } label: {
                        Label("Reset position & zoom", systemImage: "scope")
                    }
                }
            }
            .navigationTitle("Adjust fractal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func typeChip(_ t: FractalType) -> some View {
        let selected = vm.parameters.type == t
        return Button {
            vm.parameters.type = t
            Haptics.tap()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: t.symbol).font(.title3)
                Text(t.title).font(.caption.weight(.medium))
            }
            .frame(width: 84, height: 64)
            .background(selected ? AnyShapeStyle(Theme.accent) : Theme.card,
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .foregroundStyle(selected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? Color.white.opacity(0.6) : .clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func labeledSlider(_ title: String, value: Binding<Double>,
                               in range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(String(format: "%.3f", value.wrappedValue))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
        }
    }
}
