import QuartzCore

/// Drives the "fractal formation" animation off a `CADisplayLink` so the reveal is
/// tied to the device's real refresh rate (smooth on 60 / 120 Hz alike).
///
/// The animation runs in repeating cycles — each cycle grows from a single seed to
/// the full fractal — and keeps looping until the user pauses/stops or a hard
/// `maxTotal` time cap is reached. `onProgress` reports the *current cycle's*
/// progress 0…1; `onComplete` fires once when the time cap is hit.
@MainActor
final class FormationDriver: NSObject {
    /// Called every frame with the current cycle's progress in 0…1.
    var onProgress: ((Double) -> Void)?
    /// Called once when the overall `maxTotal` time budget is exhausted.
    var onComplete: (() -> Void)?

    private var link: CADisplayLink?
    private var cycle: CFTimeInterval = 2.4        // one seed→full build
    private var hold: CFTimeInterval = 0.6         // pause at full before regrowing
    private var maxTotal: CFTimeInterval = 180     // hard stop (default 3 min)
    private var elapsed: CFTimeInterval = 0        // accumulated running time
    private var lastTimestamp: CFTimeInterval = 0

    /// A session is active (running or paused) once started, until stop/cap.
    private(set) var isActive = false
    /// Currently ticking (false while paused).
    var isRunning: Bool { link != nil }

    /// Start a fresh looping session.
    func start(cycle: CFTimeInterval, hold: CFTimeInterval = 0.6, maxTotal: CFTimeInterval) {
        stop()
        self.cycle = max(0.4, cycle)
        self.hold = max(0, hold)
        self.maxTotal = max(1, maxTotal)
        elapsed = 0
        isActive = true
        onProgress?(0)
        resume()
    }

    /// Apply new pacing to an already-running session (so changing Speed / Max run
    /// time in Settings takes effect immediately, without restarting from the seed).
    func update(cycle: CFTimeInterval? = nil, maxTotal: CFTimeInterval? = nil) {
        if let cycle { self.cycle = max(0.4, cycle) }
        if let maxTotal { self.maxTotal = max(1, maxTotal) }
    }

    /// Freeze on the current frame; the partial fractal stays on screen.
    func pause() {
        link?.invalidate()
        link = nil
    }

    /// Continue a paused session from where it left off.
    func resume() {
        guard isActive, link == nil else { return }
        lastTimestamp = 0
        let l = CADisplayLink(target: self, selector: #selector(step(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }

    /// End the session entirely.
    func stop() {
        link?.invalidate()
        link = nil
        isActive = false
    }

    @objc private func step(_ link: CADisplayLink) {
        // Skip the first tick so we can measure a real delta.
        if lastTimestamp == 0 { lastTimestamp = link.timestamp; return }
        elapsed += link.timestamp - lastTimestamp
        lastTimestamp = link.timestamp

        if elapsed >= maxTotal {
            stop()
            onProgress?(1.0)
            onComplete?()
            return
        }

        // Per-cycle progress: grow over `cycle`, then hold at full over `hold`.
        let phase = elapsed.truncatingRemainder(dividingBy: cycle + hold)
        onProgress?(min(1.0, phase / cycle))
    }
}
