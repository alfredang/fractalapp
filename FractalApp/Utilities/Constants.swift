import Foundation
import UIKit

enum Constants {
    static let appName = "Fractal Wallpaper"
    /// Export resolution for "Save to Photos" (square-ish, high quality).
    static let exportLongEdge = 2048
    static let supportURL = URL(string: "https://www.tertiaryinfotech.com")!
}

extension Comparable {
    /// Clamp a value into a closed range.
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

enum Haptics {
    static func tap() {
        let g = UIImpactFeedbackGenerator(style: .light)
        g.impactOccurred()
    }
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
