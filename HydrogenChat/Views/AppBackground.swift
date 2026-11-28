import SwiftUI

/// Радиальный фон из макета Figma.
struct AppBackground: View {
    var body: some View {
        RadialGradient(
            gradient: Gradient(colors: [Theme.gradientCenter, Theme.gradientMid, Theme.gradientEdge]),
            center: UnitPoint(x: 0.33, y: 0.56),
            startRadius: 0,
            endRadius: 300
        )
    }
}
