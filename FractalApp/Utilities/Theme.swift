import SwiftUI

/// Minimal brand tokens shared across the tab chrome (Feedback / About). The
/// fractal canvas itself paints its own colours via the palette system.
enum Theme {
    /// Brand accent — a violet that sits between the app's pink→cyan gradient.
    static let accent = Color(red: 0.62, green: 0.45, blue: 0.98)

    /// Grouped-card surface, matching the app's translucent house style.
    static let card = AnyShapeStyle(.ultraThinMaterial)
}
