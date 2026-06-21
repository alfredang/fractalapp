import SwiftUI

/// A rounded gradient chip representing a colour palette.
struct PaletteSwatch: View {
    let palette: ColorPalette
    var selected: Bool = false

    var body: some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(LinearGradient(colors: palette.swatch, startPoint: .leading, endPoint: .trailing))
            .frame(height: 36)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(selected ? Color.white : Color.white.opacity(0.12),
                                  lineWidth: selected ? 2.5 : 1)
            )
            .overlay(alignment: .bottomLeading) {
                Text(palette.title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white)
                    .shadow(radius: 2)
                    .padding(6)
            }
    }
}
