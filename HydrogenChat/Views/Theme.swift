import SwiftUI
import UIKit

/// Дизайн-токены: цвета, шрифты, радиусы.
/// Значения — ориентир под стиль Claude; при наличии макета Figma сверьте и поправьте.
/// Шрифты Anthropic (Styrene B / Tiempos) коммерческие, поэтому используются
/// системные fallback: SF Pro (UI), New York / serif (текст), SF Mono (код).
enum Theme {
    static let accent = Color(light: 0xC96442, dark: 0xD97757)
    static let background = Color(light: 0xF5F4EE, dark: 0x262624)
    static let userBubble = Color(light: 0xE9E6DC, dark: 0x3A3936)
    static let assistantText = Color(light: 0x1F1E1D, dark: 0xEDEBE6)
    static let secondaryText = Color(light: 0x6B6A66, dark: 0x9C9A92)
    static let border = Color(light: 0xDDDAD0, dark: 0x3D3C38)
    static let inputBackground = Color(light: 0xFFFFFF, dark: 0x30302E)
    static let codeBackground = Color(light: 0x1F1E1D, dark: 0x1A1A19)
    static let codeHeader = Color(light: 0x2D2C2A, dark: 0x262624)
    static let codeText = Color(light: 0xF5F4EE, dark: 0xEDEBE6)

    static let bodyFont = Font.system(size: 17, design: .serif)
    static let codeFont = Font.system(size: 13, design: .monospaced)
    static let uiFont = Font.system(size: 15, weight: .regular, design: .default)

    /// Anthropic Serif Display Bold (файл из UIAppFonts). Заголовки.
    static func displayFont(size: CGFloat) -> Font {
        Font.custom("AnthropicSerifDisplay-Bold", size: size)
    }

    /// Anthropic Serif Bold (файл из UIAppFonts). Жирный акцент.
    static func serifBoldFont(size: CGFloat) -> Font {
        Font.custom("AnthropicSerif-Bold", size: size)
    }

    static let bubbleRadius: CGFloat = 18
    static let inputRadius: CGFloat = 22
}

extension Color {
    /// Цвет с разными значениями для светлой и тёмной темы.
    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { trait in
            let hex = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}
