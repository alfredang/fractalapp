import Foundation

/// The complete, serialisable description of a single fractal image. Everything
/// the renderer needs lives here, so a `FractalParameters` value can be saved,
/// restored, shared as a preset, or derived from a text seed.
struct FractalParameters: Equatable, Codable {
    var type: FractalType = .mandelbrot
    var palette: ColorPalette = .aurora

    /// View centre in the complex plane.
    var centerX: Double = -0.5
    var centerY: Double = 0.0
    /// Half-height of the view in complex-plane units. Smaller = deeper zoom.
    var scale: Double = 1.3

    /// Seed point `c` for Julia / Phoenix families.
    var seedX: Double = -0.8
    var seedY: Double = 0.156

    /// Detail / escape iterations.
    var iterations: Int = 220

    /// Colouring controls.
    var colorShift: Double = 0.0      // 0…1 hue offset around the palette
    var colorDensity: Double = 1.0    // 0.2…4 banding frequency
    var interior: Double = 0.0        // 0…1 brightness of the trapped interior

    static let defaultZoomLevels: ClosedRange<Double> = 0.0000005...3.0

    /// A friendly description of the current zoom factor (1× = `scale` 1.3).
    var zoomFactor: Double { 1.3 / scale }
}
