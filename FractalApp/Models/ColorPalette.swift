import Foundation
import SwiftUI

/// Named colour schemes. `rawValue` selects the palette branch in the shader
/// (`paletteColor()` in `Fractals.metal`), so keep the ordering in sync.
enum ColorPalette: Int32, CaseIterable, Identifiable, Codable {
    case aurora   = 0
    case inferno  = 1
    case ocean    = 2
    case neon     = 3
    case sunset   = 4
    case viridis  = 5
    case candy    = 6
    case mono     = 7

    var id: Int32 { rawValue }

    var title: String {
        switch self {
        case .aurora:  "Aurora"
        case .inferno: "Inferno"
        case .ocean:   "Ocean"
        case .neon:    "Neon"
        case .sunset:  "Sunset"
        case .viridis: "Viridis"
        case .candy:   "Candy"
        case .mono:    "Mono"
        }
    }

    /// A few representative stops, used to draw the swatch in the UI.
    var swatch: [Color] {
        switch self {
        case .aurora:  [Color(red: 0.02, green: 0.05, blue: 0.20), Color(red: 0.10, green: 0.80, blue: 0.70), Color(red: 0.60, green: 0.95, blue: 0.50)]
        case .inferno: [Color(red: 0.0, green: 0.0, blue: 0.05), Color(red: 0.75, green: 0.12, blue: 0.30), Color(red: 1.0, green: 0.90, blue: 0.40)]
        case .ocean:   [Color(red: 0.01, green: 0.05, blue: 0.15), Color(red: 0.0, green: 0.45, blue: 0.75), Color(red: 0.55, green: 0.95, blue: 0.95)]
        case .neon:    [Color(red: 0.05, green: 0.0, blue: 0.15), Color(red: 0.95, green: 0.10, blue: 0.85), Color(red: 0.20, green: 0.95, blue: 0.95)]
        case .sunset:  [Color(red: 0.10, green: 0.02, blue: 0.20), Color(red: 0.95, green: 0.35, blue: 0.25), Color(red: 1.0, green: 0.85, blue: 0.45)]
        case .viridis: [Color(red: 0.27, green: 0.0, blue: 0.33), Color(red: 0.13, green: 0.57, blue: 0.55), Color(red: 0.99, green: 0.91, blue: 0.14)]
        case .candy:   [Color(red: 0.15, green: 0.05, blue: 0.25), Color(red: 0.95, green: 0.45, blue: 0.75), Color(red: 0.55, green: 0.85, blue: 1.0)]
        case .mono:    [Color.black, Color.gray, Color.white]
        }
    }
}
