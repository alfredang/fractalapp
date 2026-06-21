import Foundation

/// A curated, hand-tuned starting point shown in the gallery.
struct FractalPreset: Identifiable {
    let id = UUID()
    let name: String
    let parameters: FractalParameters

    static let all: [FractalPreset] = [
        FractalPreset(name: "Seahorse Valley", parameters: {
            var p = FractalParameters()
            p.type = .mandelbrot; p.palette = .aurora
            p.centerX = -0.745; p.centerY = 0.113; p.scale = 0.018
            p.iterations = 380; p.colorDensity = 1.6; p.colorShift = 0.1
            return p
        }()),
        FractalPreset(name: "Electric Julia", parameters: {
            var p = FractalParameters()
            p.type = .julia; p.palette = .neon
            p.seedX = -0.8; p.seedY = 0.156; p.scale = 1.5
            p.iterations = 300; p.colorDensity = 1.3; p.colorShift = 0.4
            return p
        }()),
        FractalPreset(name: "Burning Bow", parameters: {
            var p = FractalParameters()
            p.type = .burningShip; p.palette = .inferno
            p.centerX = -1.755; p.centerY = -0.03; p.scale = 0.12
            p.iterations = 300; p.colorDensity = 1.1
            return p
        }()),
        FractalPreset(name: "Deep Ocean", parameters: {
            var p = FractalParameters()
            p.type = .mandelbrot; p.palette = .ocean
            p.centerX = -0.16; p.centerY = 1.0405; p.scale = 0.026
            p.iterations = 360; p.colorDensity = 1.8; p.colorShift = 0.6
            return p
        }()),
        FractalPreset(name: "Candy Spiral", parameters: {
            var p = FractalParameters()
            p.type = .julia; p.palette = .candy
            p.seedX = 0.285; p.seedY = 0.01; p.scale = 1.4
            p.iterations = 260; p.colorDensity = 1.5; p.colorShift = 0.2
            return p
        }()),
        FractalPreset(name: "Phoenix Bloom", parameters: {
            var p = FractalParameters()
            p.type = .phoenix; p.palette = .sunset
            p.seedX = 0.5667; p.seedY = -0.5; p.scale = 1.6
            p.iterations = 240; p.colorDensity = 1.2; p.colorShift = 0.5
            return p
        }()),
        FractalPreset(name: "Tricorn Star", parameters: {
            var p = FractalParameters()
            p.type = .tricorn; p.palette = .viridis
            p.centerX = 0; p.centerY = 0; p.scale = 1.6
            p.iterations = 220; p.colorDensity = 1.4
            return p
        }()),
        FractalPreset(name: "Celtic Heart", parameters: {
            var p = FractalParameters()
            p.type = .celtic; p.palette = .candy
            p.centerX = -0.6; p.centerY = 0; p.scale = 1.3
            p.iterations = 260; p.colorDensity = 1.3; p.colorShift = 0.7
            return p
        }()),
    ]
}
