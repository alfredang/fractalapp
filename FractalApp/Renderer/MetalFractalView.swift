import SwiftUI
import MetalKit

/// SwiftUI wrapper around an `MTKView` driven by a shared `FractalRenderer`.
/// Pinch to zoom and drag to pan; both feed back into the bound parameters.
struct MetalFractalView: UIViewRepresentable {
    let renderer: FractalRenderer
    @Binding var parameters: FractalParameters
    /// When non-nil a formation animation is in progress and the view free-runs at
    /// 60fps, capping each frame's escape iterations at this value.
    var revealIterationCap: Int? = nil
    /// Transient `scale` multiplier for the formation's cinematic zoom-in.
    var formationScaleMultiplier: Double = 1.0
    /// Transient radial reveal (0 = seed dot, 1 = full frame).
    var formationGrowth: Double = 1.0
    /// True while a formation session is paused — freezes the current frame.
    var formationPaused: Bool = false
    var interactive: Bool = true

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: renderer.device)
        view.delegate = renderer
        view.colorPixelFormat = .bgra8Unorm
        view.framebufferOnly = true
        view.isOpaque = true
        view.enableSetNeedsDisplay = true        // redraw only when asked
        view.isPaused = true
        view.preferredFramesPerSecond = 60
        view.contentMode = .scaleToFill

        if interactive {
            let pinch = UIPinchGestureRecognizer(target: context.coordinator,
                                                 action: #selector(Coordinator.handlePinch(_:)))
            let pan = UIPanGestureRecognizer(target: context.coordinator,
                                             action: #selector(Coordinator.handlePan(_:)))
            let doubleTap = UITapGestureRecognizer(target: context.coordinator,
                                                   action: #selector(Coordinator.handleDoubleTap(_:)))
            doubleTap.numberOfTapsRequired = 2
            view.addGestureRecognizer(pinch)
            view.addGestureRecognizer(pan)
            view.addGestureRecognizer(doubleTap)
        }
        renderer.parameters = parameters
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        renderer.parameters = parameters
        renderer.revealIterationCap = revealIterationCap
        renderer.formationScaleMultiplier = formationScaleMultiplier
        renderer.formationGrowth = formationGrowth
        // Free-run (GPU recomputes every frame) only while a session is actively
        // advancing. Paused or idle → redraw once on demand (freezes the frame).
        let live = revealIterationCap != nil && !formationPaused
        view.isPaused = !live
        view.enableSetNeedsDisplay = !live
        if !live { view.setNeedsDisplay() }
    }

    final class Coordinator: NSObject {
        private let parent: MetalFractalView
        private var baseScale: Double = 1.0
        private var baseCenter: (x: Double, y: Double) = (0, 0)

        init(_ parent: MetalFractalView) { self.parent = parent }

        @objc func handlePinch(_ g: UIPinchGestureRecognizer) {
            if g.state == .began { baseScale = parent.parameters.scale }
            let proposed = baseScale / Double(g.scale)
            parent.parameters.scale = min(max(proposed, FractalParameters.defaultZoomLevels.lowerBound),
                                          FractalParameters.defaultZoomLevels.upperBound)
        }

        @objc func handlePan(_ g: UIPanGestureRecognizer) {
            guard let v = g.view else { return }
            if g.state == .began {
                baseCenter = (parent.parameters.centerX, parent.parameters.centerY)
            }
            let t = g.translation(in: v)
            let w = Double(v.bounds.width), h = Double(v.bounds.height)
            guard w > 0, h > 0 else { return }
            let aspect = w / h
            let scale = parent.parameters.scale
            parent.parameters.centerX = baseCenter.x - Double(t.x) * 2 * aspect * scale / w
            parent.parameters.centerY = baseCenter.y + Double(t.y) * 2 * scale / h
        }

        @objc func handleDoubleTap(_ g: UITapGestureRecognizer) {
            // Zoom in 2× toward the tapped point.
            guard let v = g.view else { return }
            let p = g.location(in: v)
            let w = Double(v.bounds.width), h = Double(v.bounds.height)
            guard w > 0, h > 0 else { return }
            let aspect = w / h
            let scale = parent.parameters.scale
            let uvx = (Double(p.x) / w) * 2 - 1
            let uvy = 1 - (Double(p.y) / h) * 2
            let cx = parent.parameters.centerX + uvx * aspect * scale
            let cy = parent.parameters.centerY + uvy * scale
            let newScale = max(scale / 2, FractalParameters.defaultZoomLevels.lowerBound)
            parent.parameters.centerX = cx
            parent.parameters.centerY = cy
            parent.parameters.scale = newScale
        }
    }
}
