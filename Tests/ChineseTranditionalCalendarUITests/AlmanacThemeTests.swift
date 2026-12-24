import SwiftUI
import Testing
@testable import ChineseTranditionalCalendarUI

@Suite("Almanac theme")
struct AlmanacThemeTests {

    @Test("Only the traditional theme draws an almanac page")
    func pageStyles() {
        #expect(CalendarTheme.default.pageStyle == .plain)
        #expect(CalendarTheme().pageStyle == .plain)
        #expect(CalendarTheme.traditional.pageStyle == .almanac)
        #expect(CalendarTheme.traditional.adapted(toColumnWidth: 50).pageStyle == .almanac)
    }

    @Test("Every text and background pair meets WCAG AA (4.5:1)", arguments: [false, true])
    func contrast(dark: Bool) {
        typealias P = AlmanacPalette
        let pairs: [(String, P.Ink, P.Ink)] = [
            ("ink", P.ink, P.paper),
            ("faded ink", P.fadedInk, P.paper),
            ("green", P.green, P.paper),
            ("red", P.red, P.paper),
            ("text on a seal", P.bandText, P.seal),
            ("text on a term badge", P.paper, P.green),
            ("header", P.bandText, P.band),
        ]
        for (name, text, background) in pairs {
            let ratio = contrastRatio(
                dark ? text.dark : text.light, dark ? background.dark : background.light)
            #expect(ratio >= 4.5, "\(name): \(ratio)")
        }
    }

    #if !os(watchOS)
    @Test("Each Chinese script has its own Weibei, and other languages none")
    func calligraphyFaces() {
        #expect(AlmanacCalligraphy.postScriptName(for: .zhHans) == "WeibeiSC-Bold")
        #expect(AlmanacCalligraphy.postScriptName(for: .zhHant) == "WeibeiTC-Bold")
        #expect(AlmanacCalligraphy.postScriptName(for: .en) == nil)
        #expect(AlmanacCalligraphy.postScriptName(for: .es) == nil)
    }
    #endif

    private func contrastRatio(_ a: UInt32, _ b: UInt32) -> Double {
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    private func luminance(_ hex: UInt32) -> Double {
        func channel(_ shift: UInt32) -> Double {
            let value = Double(hex >> shift & 0xFF) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }
}
