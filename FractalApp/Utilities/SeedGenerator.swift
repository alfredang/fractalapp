import Foundation

/// Turns a text/number *seed* into a fully-formed `FractalParameters` value,
/// deterministically: the same seed always yields the same artwork. This is the
/// app's headline feature — "type a word, get a fractal".
enum SeedGenerator {

    /// Deterministic 64-bit FNV-1a hash of a string (stable across launches,
    /// unlike `Hashable`/`hashValue` which is randomly seeded per process).
    static func hash(_ s: String) -> UInt64 {
        var h: UInt64 = 0xcbf29ce484222325
        for byte in s.lowercased().utf8 {
            h ^= UInt64(byte)
            h = h &* 0x00000100000001B3
        }
        return h
    }

    /// A small deterministic PRNG seeded from the hash, so we can pull several
    /// independent 0…1 values from one seed.
    private struct Splitmix {
        var state: UInt64
        mutating func next() -> UInt64 {
            state = state &+ 0x9E3779B97F4A7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            return z ^ (z >> 31)
        }
        mutating func unit() -> Double { Double(next() >> 11) * (1.0 / 9007199254740992.0) }
        mutating func range(_ lo: Double, _ hi: Double) -> Double { lo + unit() * (hi - lo) }
    }

    /// Build parameters from a free-text seed.
    static func parameters(from seed: String) -> FractalParameters {
        let trimmed = seed.trimmingCharacters(in: .whitespacesAndNewlines)
        var rng = Splitmix(state: hash(trimmed.isEmpty ? "fractal" : trimmed))
        var p = FractalParameters()

        p.type = FractalType.allCases[Int(rng.next() % UInt64(FractalType.allCases.count))]
        p.palette = ColorPalette.allCases[Int(rng.next() % UInt64(ColorPalette.allCases.count))]

        if p.type.usesSeedPoint {
            // Pick a seed point near the interesting boundary region.
            p.seedX = rng.range(-0.9, 0.4)
            p.seedY = rng.range(-0.9, 0.9)
            p.centerX = 0
            p.centerY = 0
            p.scale = 1.5
        } else {
            // Land somewhere lively on the set's edge, gently zoomed in.
            p.centerX = rng.range(-1.4, 0.4)
            p.centerY = rng.range(-1.1, 1.1)
            p.scale = rng.range(0.04, 1.3)
        }
        p.iterations = Int(rng.range(160, 420))
        p.colorShift = rng.unit()
        p.colorDensity = rng.range(0.5, 2.4)
        p.interior = rng.unit() < 0.3 ? rng.range(0.2, 0.7) : 0
        return p
    }

    /// A short shareable code that reproduces a parameter set.
    static func code(for p: FractalParameters) -> String {
        let v = "\(p.type.rawValue).\(p.palette.rawValue)"
        return "FR-\(v)-\(String(hash(v + "\(p.centerX)\(p.centerY)\(p.scale)"), radix: 36).uppercased().prefix(6))"
    }
}
