#if !os(watchOS)
import ChineseAstrologyCalendar
import CoreText
import SwiftUI

/// The almanac's display face for Chinese: Weibei, a stele script whose heavy
/// strokes carry the brush ink. Weibei SC draws Simplified and Weibei TC
/// Traditional.
///
/// Weibei is licensed to Apple, so it must never be bundled (TN3214). The system
/// offers it as a download, registered for one process at a time; until it is
/// there, text keeps its system font.
@MainActor
@Observable
final class AlmanacCalligraphy {
    static let shared = AlmanacCalligraphy()

    private var registered: Set<String> = []
    @ObservationIgnored private var requested: Set<String> = []

    /// WidgetKit draws text blank in a font registered at run time, and tests
    /// must not depend on a download, so only apps use it.
    private let isApp = Bundle.main.bundleURL.pathExtension == "app"

    nonisolated static func postScriptName(for language: DisplayLanguage) -> String? {
        switch language {
        case .zhHans: "WeibeiSC-Bold"
        case .zhHant: "WeibeiTC-Bold"
        default: nil
        }
    }

    /// The face for `language`, once it can be drawn with.
    func fontName(for language: DisplayLanguage) -> String? {
        guard let name = Self.postScriptName(for: language), registered.contains(name) else { return nil }
        return name
    }

    /// Asks the system for the face, downloading it the first time. A failed
    /// request is made again the next time a view asks.
    func request(for language: DisplayLanguage) {
        guard isApp, let name = Self.postScriptName(for: language), !registered.contains(name) else { return }
        if Self.isAvailable(name) {
            registered.insert(name)
            return
        }
        guard requested.insert(name).inserted else { return }
        let descriptor = CTFontDescriptorCreateWithNameAndSize(name as CFString, 0)
        CTFontDescriptorMatchFontDescriptorsWithProgressHandler([descriptor] as CFArray, nil) { @Sendable state, _ in
            if state == .didFinish || state == .didFailWithError {
                Task { @MainActor in AlmanacCalligraphy.shared.finish(name) }
            }
            return true
        }
    }

    private func finish(_ name: String) {
        requested.remove(name)
        if Self.isAvailable(name) { registered.insert(name) }
    }

    /// CoreText substitutes another font for a name it can't find, so compare
    /// the name it resolved to.
    private static func isAvailable(_ name: String) -> Bool {
        CTFontCopyPostScriptName(CTFontCreateWithName(name as CFString, 12, nil)) as String == name
    }
}
#endif
