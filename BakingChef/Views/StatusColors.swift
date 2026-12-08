import SwiftUI
import UIKit

/// Status colors with enough contrast for text (WCAG ≥ 4.5:1) on white and grouped list backgrounds.
/// The system orange/red/blue/green are too light in light mode (2.2–4.0:1); dark mode keeps them.
extension Color {
    /// Due now, deviations, missing translations.
    static let warning = adaptive(light: 0xB25000, dark: .systemOrange)
    static let overdue = adaptive(light: 0xC9341F, dark: .systemRed)
    static let paused = adaptive(light: 0x0062CC, dark: .systemBlue)
    static let done = adaptive(light: 0x1E7D34, dark: .systemGreen)

    private static func adaptive(light hex: Int, dark: UIColor) -> Color {
        let light = UIColor(red: CGFloat(hex >> 16 & 0xFF) / 255,
                            green: CGFloat(hex >> 8 & 0xFF) / 255,
                            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        return Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}
