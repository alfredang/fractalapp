import SwiftUI

/// Settings tab — tunes the live formation simulation. Shares the same view model
/// as the Create tab, so changes apply immediately (speed & max time on the next
/// replay; the zoom toggle takes effect right away).
struct SettingsView: View {
    @Bindable var vm: FractalViewModel

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    labeledRow("Speed", value: speedLabel) {
                        HStack(spacing: 8) {
                            Image(systemName: "tortoise.fill").foregroundStyle(.secondary)
                            Slider(value: $vm.formationSpeed, in: 0...1)
                            Image(systemName: "hare.fill").foregroundStyle(.secondary)
                        }
                    }
                    labeledRow("Max run time", value: maxTimeLabel) {
                        Slider(value: $vm.maxFormationDuration, in: 15...600, step: 15)
                    }
                } header: {
                    Text("Simulation")
                } footer: {
                    Text("The fractal grows from a single seed and keeps looping until you pause it or the max run time is reached. A slower speed reveals the detail more clearly.")
                }

                Section {
                    Toggle("Cinematic zoom-in", isOn: $vm.formationZoomEnabled)
                    if vm.formationZoomEnabled {
                        labeledRow("Zoom amount", value: zoomLabel) {
                            HStack(spacing: 8) {
                                Image(systemName: "minus.magnifyingglass").foregroundStyle(.secondary)
                                Slider(value: $vm.formationZoom, in: 1...6)
                                Image(systemName: "plus.magnifyingglass").foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("Zoom")
                } footer: {
                    Text("When on, the view starts zoomed out and dives into the framing as the fractal forms. Turn off for a steady, in-place growth.")
                }

                Section {
                    Button {
                        vm.playFormation()
                    } label: {
                        Label("Replay formation", systemImage: "play.circle.fill")
                    }
                    if vm.isForming {
                        Button(role: .destructive) {
                            vm.stopFormation()
                        } label: {
                            Label("Stop simulation", systemImage: "stop.circle.fill")
                        }
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }

    // MARK: Rows & labels

    private func labeledRow<Content: View>(_ title: String, value: String,
                                           @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(value).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            content()
        }
    }

    private var speedLabel: String {
        switch vm.formationSpeed {
        case ..<0.2: "Very slow"
        case ..<0.45: "Slow"
        case ..<0.7: "Medium"
        case ..<0.9: "Fast"
        default: "Very fast"
        }
    }

    private var zoomLabel: String {
        switch vm.formationZoom {
        case ..<1.2: "Off"
        case ..<2.2: "Subtle"
        case ..<3.5: "Cinematic"
        default: "Deep dive"
        }
    }

    private var maxTimeLabel: String {
        let total = Int(vm.maxFormationDuration.rounded())
        let m = total / 60, s = total % 60
        return m > 0 ? String(format: "%d:%02d", m, s) : "\(s)s"
    }
}

#Preview {
    SettingsView(vm: FractalViewModel()).preferredColorScheme(.dark)
}
