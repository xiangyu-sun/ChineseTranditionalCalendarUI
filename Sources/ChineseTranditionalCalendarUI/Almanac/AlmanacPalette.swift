import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// The two inks and the paper of the almanac style, as light and dark sRGB
/// values. Kept as numbers so that tests can check their contrast.
enum AlmanacPalette {
    struct Ink: Sendable {
        let light: UInt32
        let dark: UInt32

        var color: Color {
            #if os(watchOS)
            Color(hex: dark)
            #elseif canImport(UIKit)
            Color(uiColor: UIColor { [light, dark] traits in
                UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
            })
            #else
            Color(nsColor: NSColor(name: nil) { [light, dark] appearance in
                let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                return NSColor(Color(hex: isDark ? dark : light))
            })
            #endif
        }
    }

    /// Newsprint; warm charcoal in the dark.
    static let paper = Ink(light: 0xF8F2E4, dark: 0x171411)
    static let ink = Ink(light: 0x221F1A, dark: 0xECE1CB)
    static let fadedInk = Ink(light: 0x5E4F3D, dark: 0xC9B48A)
    /// Weekdays, as on tear-off almanacs.
    static let green = Ink(light: 0x1F5E3B, dark: 0x86BA9A)
    /// Weekends, festivals and today.
    static let red = Ink(light: 0xA61C1C, dark: 0xE8796A)
    static let seal = Ink(light: 0xA61C1C, dark: 0xAC372D)
    static let rule = Ink(light: 0xD3C5A8, dark: 0x3B342B)
    static let band = Ink(light: 0xA61C1C, dark: 0x7E1C19)
    static let bandText = Ink(light: 0xFBF3DF, dark: 0xF4DFAE)
}

extension Color {
    fileprivate init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}
