import Foundation

/// The family of escape-time fractal to render. The `rawValue` is passed
/// straight to the Metal shader, so the ordering must match `fractalValue()`
/// in `Fractals.metal`.
enum FractalType: Int32, CaseIterable, Identifiable, Codable {
    case mandelbrot = 0
    case julia      = 1
    case burningShip = 2
    case tricorn    = 3
    case phoenix    = 4
    case celtic     = 5

    var id: Int32 { rawValue }

    var title: String {
        switch self {
        case .mandelbrot: "Mandelbrot"
        case .julia:      "Julia"
        case .burningShip: "Burning Ship"
        case .tricorn:    "Tricorn"
        case .phoenix:    "Phoenix"
        case .celtic:     "Celtic"
        }
    }

    var symbol: String {
        switch self {
        case .mandelbrot: "circle.hexagongrid.fill"
        case .julia:      "sparkles"
        case .burningShip: "flame.fill"
        case .tricorn:    "triangle.fill"
        case .phoenix:    "bird.fill"
        case .celtic:     "leaf.fill"
        }
    }

    var blurb: String {
        switch self {
        case .mandelbrot: "The classic set — endless detail at every zoom."
        case .julia:      "Filaments and spirals shaped by a seed point."
        case .burningShip: "Jagged, ship-like structures from absolute values."
        case .tricorn:    "The mirrored 'Mandelbar' with three-fold symmetry."
        case .phoenix:    "Swirling tendrils with a feedback term."
        case .celtic:     "Heart-shaped lobes from a folded Mandelbrot."
        }
    }

    /// Fractals that read the seed point `c` as a free parameter.
    var usesSeedPoint: Bool {
        self == .julia || self == .phoenix
    }
}
