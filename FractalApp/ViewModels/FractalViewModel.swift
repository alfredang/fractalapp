import SwiftUI
import Observation

@MainActor
@Observable
final class FractalViewModel {
    /// The live image description, bound into the Metal view.
    var parameters = FractalParameters()
    /// Text in the seed field.
    var seedText = ""

    /// Transient UI state.
    var toast: String?
    var isSaving = false
    var shareImage: UIImage?
    /// Set when a wallpaper-resolution image has just been saved, to show the
    /// "how to set it" guidance sheet.
    var showWallpaperGuide = false

    /// Formation-simulation state. `formationProgress` runs 0→1 each cycle while the
    /// fractal grows from a seed; `isForming` means a session is active (running OR
    /// paused) and gates the live render's free-run; `isPaused` freezes the frame.
    private(set) var isForming = false
    private(set) var isPaused = false
    private(set) var formationProgress: Double = 1.0
    private let formation = FormationDriver()

    /// User-tunable simulation feel (persisted). `formationSpeed` 0…1 (0 = slowest,
    /// most cinematic). `formationZoom` 1…6 = how far the view starts zoomed-out
    /// before diving into the final framing. `maxFormationDuration` = hard time cap
    /// in seconds before the looping simulation settles on the finished image.
    var formationSpeed: Double = 0.30 {
        didSet {
            UserDefaults.standard.set(formationSpeed, forKey: "formationSpeed")
            if isForming { formation.update(cycle: cycleDuration) }   // apply live
        }
    }
    var formationZoomEnabled: Bool = true {
        didSet { UserDefaults.standard.set(formationZoomEnabled, forKey: "formationZoomEnabled") }
    }
    var formationZoom: Double = 2.5 {
        didSet { UserDefaults.standard.set(formationZoom, forKey: "formationZoom") }
    }
    var maxFormationDuration: Double = 180 {   // 3 minutes
        didSet {
            UserDefaults.standard.set(maxFormationDuration, forKey: "maxFormationDuration")
            if isForming { formation.update(maxTotal: maxFormationDuration.clamped(to: 5...600)) }
        }
    }

    /// The renderer is created lazily; `nil` only if Metal is unavailable.
    let renderer: FractalRenderer?

    init() {
        renderer = FractalRenderer()
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "formationSpeed") != nil {
            formationSpeed = defaults.double(forKey: "formationSpeed")
        }
        if defaults.object(forKey: "formationZoomEnabled") != nil {
            formationZoomEnabled = defaults.bool(forKey: "formationZoomEnabled")
        }
        if defaults.object(forKey: "formationZoom") != nil {
            formationZoom = defaults.double(forKey: "formationZoom")
        }
        if defaults.object(forKey: "maxFormationDuration") != nil {
            maxFormationDuration = defaults.double(forKey: "maxFormationDuration")
        }
        // Open on a colorful, frame-filling Julia set for a strong first impression.
        var initial = FractalPreset.all.first(where: { $0.name == "Electric Julia" })?.parameters
            ?? FractalParameters()
        // Screenshot/demo hook: launch with FRACTAL_DEMO=<preset name> to open on a preset.
        if let demo = ProcessInfo.processInfo.environment["FRACTAL_DEMO"],
           let preset = FractalPreset.all.first(where: { $0.name == demo }) {
            initial = preset.parameters
            seedText = preset.name
        }
        parameters = initial
    }

    var metalAvailable: Bool { renderer != nil }

    // MARK: Formation simulation

    /// The escape-iteration ceiling the live renderer should use right now. `nil`
    /// renders at full detail; during the build-up it climbs from 1 to the target.
    var revealIterationCap: Int? {
        guard isForming else { return nil }
        let target = max(20, parameters.iterations)
        // Ease-out so coarse structure appears fast and the fine boundary detail
        // blooms in toward the end — the way escape-time fractals actually resolve.
        let eased = 1 - pow(1 - formationProgress, 2.2)
        return max(1, Int((Double(target) * eased).rounded()))
    }

    /// Number of iterations currently being computed, for the on-screen readout.
    var formingIterations: Int { revealIterationCap ?? max(20, parameters.iterations) }

    /// Transient `scale` multiplier for the cinematic zoom-in: starts at
    /// `formationZoom` (zoomed out) and eases to 1.0 (the user's framing).
    var formationScaleMultiplier: Double {
        guard isForming, formationZoomEnabled, formationZoom > 1.0 else { return 1.0 }
        // Smoothstep so the dive decelerates gracefully into the final frame.
        let p = formationProgress
        let eased = p * p * (3 - 2 * p)
        return formationZoom + (1.0 - formationZoom) * eased
    }

    /// Transient radial reveal: a seed dot at progress 0 blooming to the full frame
    /// at progress 1. `1.0` (no session) shows the whole fractal.
    var formationGrowth: Double {
        guard isForming else { return 1.0 }
        let eased = 1 - pow(1 - formationProgress, 1.8)   // ease-out bloom
        return (0.05 + 0.95 * eased).clamped(to: 0...1)
    }

    /// Per-cycle duration from the speed setting (0 = slow 7s build, 1 = brisk 1.2s).
    private var cycleDuration: Double {
        let slowest = 7.0, fastest = 1.2
        return slowest + (fastest - slowest) * formationSpeed.clamped(to: 0...1)
    }

    /// Start (or restart) the looping formation: grow from a seed to the full
    /// fractal, repeating until the user pauses/stops or the time cap is reached.
    func playFormation() {
        guard metalAvailable else { return }
        isForming = true
        isPaused = false
        formationProgress = 0
        formation.onProgress = { [weak self] p in self?.formationProgress = p }
        formation.onComplete = { [weak self] in          // hit the max-time cap
            self?.formationProgress = 1.0
            self?.isForming = false
            self?.isPaused = false
        }
        formation.start(cycle: cycleDuration, maxTotal: maxFormationDuration.clamped(to: 5...600))
    }

    /// Freeze the simulation on the current frame; the partial fractal stays shown.
    func pauseFormation() {
        guard isForming, !isPaused else { return }
        formation.pause()
        isPaused = true
    }

    /// Resume a paused simulation.
    func resumeFormation() {
        guard isForming, isPaused else { return }
        formation.resume()
        isPaused = false
    }

    /// End the session and settle on the finished, full-detail fractal.
    func stopFormation() {
        formation.stop()
        formationProgress = 1.0
        isForming = false
        isPaused = false
    }

    // MARK: Actions

    func applySeed() {
        let seed = seedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !seed.isEmpty else { return }
        parameters = SeedGenerator.parameters(from: seed)
        Haptics.tap()
        playFormation()
        showToast("Generated from “\(seed)”")
    }

    func randomize() {
        let words = ["nebula", "ember", "tide", "lotus", "quartz", "zephyr", "coral",
                     "mirage", "cobalt", "saffron", "glacier", "nova", "thorn", "halcyon"]
        let pick = words.randomElement()! + String(Int.random(in: 0...9999))
        seedText = pick
        parameters = SeedGenerator.parameters(from: pick)
        Haptics.tap()
        playFormation()
    }

    func apply(preset: FractalPreset) {
        parameters = preset.parameters
        seedText = preset.name
        Haptics.tap()
        playFormation()
    }

    func resetView() {
        withAnimation(.easeInOut(duration: 0.3)) {
            parameters.centerX = parameters.type.usesSeedPoint ? 0 : -0.5
            parameters.centerY = 0
            parameters.scale = parameters.type.usesSeedPoint ? 1.5 : 1.3
        }
        Haptics.tap()
    }

    /// Render at high resolution (square) for export/share.
    func exportImage() -> UIImage? {
        guard let renderer else { return nil }
        let long = Constants.exportLongEdge
        guard let cg = renderer.renderImage(width: long, height: long) else { return nil }
        return UIImage(cgImage: cg)
    }

    /// Render at the device's native screen resolution (portrait) so the fractal
    /// fills an iPhone wallpaper without cropping.
    func exportWallpaper() -> UIImage? {
        guard let renderer else { return nil }
        let px = UIScreen.main.nativeBounds.size      // already in portrait pixels
        let w = Int(min(px.width, px.height))
        let h = Int(max(px.width, px.height))
        guard let cg = renderer.renderImage(width: w, height: h) else { return nil }
        return UIImage(cgImage: cg)
    }

    /// Save a full-screen wallpaper to Photos, then surface "how to set it" guidance.
    func saveWallpaper() {
        guard let image = exportWallpaper() else { showToast("Couldn't render wallpaper"); return }
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                try await PhotoSaver.save(image)
                Haptics.success()
                showWallpaperGuide = true
            } catch PhotoSaver.SaveError.denied {
                showToast("Allow Photos access in Settings to save")
            } catch {
                showToast("Save failed")
            }
        }
    }

    /// Deep-link into the Photos app so the user can finish setting the wallpaper.
    func openPhotos() {
        if let url = URL(string: "photos-redirect://"), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }

    func saveToPhotos() {
        guard let image = exportImage() else { showToast("Couldn't render image"); return }
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                try await PhotoSaver.save(image)
                Haptics.success()
                showToast("Saved to Photos")
            } catch PhotoSaver.SaveError.denied {
                showToast("Allow Photos access in Settings to save")
            } catch {
                showToast("Save failed")
            }
        }
    }

    func prepareShare() {
        shareImage = exportImage()
    }

    private func showToast(_ message: String) {
        toast = message
        Task {
            try? await Task.sleep(for: .seconds(2))
            if toast == message { toast = nil }
        }
    }
}
