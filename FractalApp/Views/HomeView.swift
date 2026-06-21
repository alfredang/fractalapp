import SwiftUI

struct HomeView: View {
    @Bindable var vm: FractalViewModel
    @State private var showControls = false
    @State private var showGallery = false
    @State private var didAppear = false
    @FocusState private var seedFocused: Bool

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let renderer = vm.renderer {
                MetalFractalView(renderer: renderer,
                                 parameters: $vm.parameters,
                                 revealIterationCap: vm.revealIterationCap,
                                 formationScaleMultiplier: vm.formationScaleMultiplier,
                                 formationGrowth: vm.formationGrowth,
                                 formationPaused: vm.isPaused)
                    .ignoresSafeArea()
                    .onTapGesture { seedFocused = false }
            } else {
                unsupportedView
            }

            VStack(spacing: 0) {
                topBar
                if vm.isForming { formationBar }
                Spacer()
                seedBar
                wallpaperButton
                actionBar
            }
            .padding(.horizontal)
            .padding(.bottom, 8)

            if let toast = vm.toast {
                toastView(toast)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: vm.isForming)
        .onAppear {
            // Animate the launch fractal into existence the first time we appear.
            guard !didAppear else { return }
            didAppear = true
            vm.playFormation()
        }
        .sheet(isPresented: $showControls) {
            ControlsView(vm: vm)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showGallery) { PresetGalleryView(vm: vm) }
        .sheet(isPresented: $vm.showWallpaperGuide) {
            WallpaperGuideView(openPhotos: { vm.openPhotos() })
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: Binding(
            get: { vm.shareImage != nil },
            set: { if !$0 { vm.shareImage = nil } })) {
            if let img = vm.shareImage { ShareSheet(items: [img]) }
        }
    }

    // MARK: Subviews

    private var topBar: some View {
        HStack {
            // Tappable chip — the clearest path to "change the fractal type".
            Button { showControls = true } label: {
                HStack(spacing: 6) {
                    Image(systemName: vm.parameters.type.symbol)
                    Text(vm.parameters.type.title).font(.headline)
                    Image(systemName: "chevron.down").font(.caption2.weight(.bold))
                }
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(.ultraThinMaterial, in: Capsule())
            }
            .tint(.primary)

            Spacer()

            if vm.isForming {
                iconButton(vm.isPaused ? "play.fill" : "pause.fill") {
                    if vm.isPaused { vm.resumeFormation() } else { vm.pauseFormation() }
                }
                iconButton("stop.fill") { vm.stopFormation() }
            } else {
                iconButton("play.fill") { vm.playFormation() }
            }
            iconButton("rectangle.grid.2x2") { showGallery = true }
        }
        .padding(.top, 4)
    }

    /// Live read-out while the fractal is being computed into existence.
    private var formationBar: some View {
        HStack(spacing: 10) {
            Image(systemName: vm.isPaused ? "pause.circle.fill" : "waveform.path.ecg")
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 3) {
                Text(vm.isPaused
                     ? "Paused — \(vm.formingIterations) iterations"
                     : "Growing fractal — \(vm.formingIterations) iterations")
                    .font(.caption.weight(.medium))
                ProgressView(value: vm.formationProgress)
                    .tint(.white)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
        .padding(.top, 8)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private var seedBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "textformat")
                .foregroundStyle(.secondary)
            TextField("Type a seed — e.g. nebula", text: $vm.seedText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .focused($seedFocused)
                .onSubmit { vm.applySeed(); seedFocused = false }
            if !vm.seedText.isEmpty {
                Button {
                    vm.seedText = ""
                } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
            }
            Button {
                vm.applySeed(); seedFocused = false
            } label: {
                Text("Generate").font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .disabled(vm.seedText.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.bottom, 10)
    }

    /// Headline call-to-action — this is a wallpaper app, after all.
    private var wallpaperButton: some View {
        Button {
            vm.saveWallpaper()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: vm.isSaving ? "hourglass" : "photo.on.rectangle.angled")
                Text(vm.isSaving ? "Saving…" : "Set as Wallpaper")
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .foregroundStyle(.white)
        }
        .disabled(vm.isSaving)
        .padding(.bottom, 10)
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            actionButton("dice.fill", "Surprise") { vm.randomize() }
            actionButton("slider.horizontal.3", "Adjust") { showControls = true }
            actionButton("square.and.arrow.down", "Save") { vm.saveToPhotos() }
                .disabled(vm.isSaving)
            actionButton("square.and.arrow.up", "Share") { vm.prepareShare() }
        }
    }

    private func actionButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.title3)
                Text(label).font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .tint(.primary)
    }

    private func iconButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.headline)
                .frame(width: 38, height: 38)
                .background(.ultraThinMaterial, in: Circle())
        }
        .tint(.primary)
    }

    private func toastView(_ text: String) -> some View {
        VStack {
            Spacer()
            Text(text)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(.bottom, 200)
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .animation(.spring(duration: 0.3), value: vm.toast)
        .allowsHitTesting(false)
    }

    private var unsupportedView: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
            Text("Metal is not available on this device.")
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
        .padding()
    }
}
