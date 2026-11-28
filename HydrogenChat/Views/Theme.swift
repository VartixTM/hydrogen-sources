import SwiftUI

/// Дизайн-токены из Figma (светлая тема, экран Welcome).
/// Hex-значения взяты из переменных Figma (sds-color-*) и макета.
enum Theme {
    // Фон: радиальный градиент
    static let gradientCenter = Color.white
    static let gradientMid = Color(hex: 0xFAFAFA)
    static let gradientEdge = Color(hex: 0xE9E9E9)

    // Текст и иконки
    static let greetingText = Color(hex: 0x1A1A1F).opacity(0.7)
    static let iconDefault = Color(hex: 0x1E1E1E)
    static let placeholder = Color(hex: 0xB3B3B3)
    static let secondaryText = Color(hex: 0x7A7A7A)
    static let assistantText = Color(hex: 0x1E1E1E)

    // Поверхности
    static let inputBackground = Color.white
    static let border = Color(hex: 0xD9D9D9)
    static let disabledFill = Color(hex: 0xD9D9D9)
    static let disabledIcon = Color(hex: 0xB3B3B3)
    static let fabFill = Color(hex: 0xEADDFF)
    // Пузыри сообщений в макете не описаны: используем нейтральные токены.
    static let userBubble = Color(hex: 0xF2F2F2)

    // Блоки кода
    static let codeBackground = Color(hex: 0x1E1E1E)
    static let codeHeader = Color(hex: 0x2B2B2B)
    static let codeText = Color(hex: 0xF5F5F5)

    // Шрифты
    static let bodyFont = Font.system(size: 17, design: .serif)
    static let codeFont = Font.system(size: 13, design: .monospaced)
    static let uiFont = Font.system(size: 16)

    static func displayFont(size: CGFloat) -> Font {
        Font.custom("AnthropicSerifDisplay-Bold", size: size)
    }

    static func serifBoldFont(size: CGFloat) -> Font {
        Font.custom("AnthropicSerif-Bold", size: size)
    }

    static let bubbleRadius: CGFloat = 16
    static let inputRadius: CGFloat = 16
}

extension Color {
    /// Цвет из hex-значения, например Color(hex: 0xEADDFF).
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
