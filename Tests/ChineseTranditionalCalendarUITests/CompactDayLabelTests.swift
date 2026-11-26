import Testing
import Foundation
import SwiftUI
import ChineseAstrologyCalendar
@testable import ChineseTranditionalCalendarUI

#if canImport(UIKit)
import UIKit
private typealias PlatformFont = UIFont
#else
import AppKit
private typealias PlatformFont = NSFont
#endif

@Suite("Short Spanish cell labels")
struct CompactDayLabelTests {

    private static var allShortLabels: [String] {
        Jieqi.allCases.map(SpanishCellLabel.solarTerm)
            + ChineseFestival.allCases.map(SpanishCellLabel.festival)
            + (1...12).map(SpanishCellLabel.leapMonth)
    }

    private func width(of text: String, pointSize: CGFloat) -> CGFloat {
        (text as NSString).size(withAttributes: [.font: PlatformFont.systemFont(ofSize: pointSize)]).width
    }

    @Test("All 24 solar terms have a different short label")
    func solarTermsAreUnique() {
        let labels = Jieqi.allCases.map(SpanishCellLabel.solarTerm)
        #expect(labels.count == 24)
        #expect(Set(labels).count == 24, "\(labels)")
    }

    @Test("All festivals have a different short label")
    func festivalsAreUnique() {
        let labels = ChineseFestival.allCases.map(SpanishCellLabel.festival)
        #expect(Set(labels).count == ChineseFestival.allCases.count, "\(labels)")
    }

    @Test("A festival shares a label only with the solar term on the same day")
    func sharedLabelsAreTheSameDay() {
        let terms = Set(Jieqi.allCases.map(SpanishCellLabel.solarTerm))
        let shared = ChineseFestival.allCases.filter { terms.contains(SpanishCellLabel.festival($0)) }
        #expect(Set(shared) == [.qingming, .dongzhi])
    }

    @Test("Short labels are non-empty and at most 10 characters")
    func length() {
        for label in Self.allShortLabels {
            #expect(!label.isEmpty)
            #expect(label.count <= SpanishCellLabel.maximumLength, "\(label)")
        }
    }

    /// The narrowest default layout is the large calendar widget on a small
    /// iPhone (321 pt), where a named day's label has about 38 pt. Every label
    /// has to fit that at 7 pt, well above the scaling floor.
    @Test("Short labels fit the narrowest cell without being cut")
    func fitsNarrowCell() {
        #expect(12 * DisplayLanguage.es.cellScaleFactor(0.7) < 7)
        #expect(DayLabel.solarTerm("").cellOutset(in: .es, padding: 4) == 3)
        #expect(DayLabel.lunar("").cellOutset(in: .es, padding: 4) == 0)
        for label in Self.allShortLabels {
            let measured = width(of: label, pointSize: 7)
            #expect(measured <= 38, "\(label) \(measured)")
        }
    }

    @Test("Every full name a cell can receive maps to its short label")
    func fullNamesMap() {
        for jieqi in Jieqi.allCases {
            let label = DayLabel.solarTerm(jieqi.localizedName(in: .es))
            #expect(label.cellText(in: .es) == SpanishCellLabel.solarTerm(jieqi))
        }
        for festival in ChineseFestival.allCases {
            let label = DayLabel.festival(festival.localizedName(in: .es))
            #expect(label.cellText(in: .es) == SpanishCellLabel.festival(festival))
        }
        #expect(SpanishCellLabel.byFullName.count
            == Set(Jieqi.allCases.map { $0.localizedName(in: .es) }
                + ChineseFestival.allCases.map { $0.localizedName(in: .es) }).count + 12)
    }

    @Test("Every lunar month and day fits")
    func lunarText() {
        let months = (1...12).flatMap { number in
            [false, true].compactMap { LunarMonth(number: number, isLeap: $0) }
        }
        let texts = months.map { $0.localizedName(in: .es) } + Day.allCases.map { $0.localizedName(in: .es) }
        for text in texts {
            #expect(DayLabel.lunar(text).cellText(in: .es).count <= SpanishCellLabel.maximumLength, "\(text)")
        }
        #expect(DayLabel.lunar("6.º mes intercalar").cellText(in: .es) == "6.º bis")
        #expect(DayLabel.lunar("6.º mes").cellText(in: .es) == "6.º mes")
    }

    @Test("Minor and major terms differ in their first word")
    func pairsDifferAtTheStart() {
        #expect(SpanishCellLabel.solarTerm(.minorHeat) == "Peq. calor")
        #expect(SpanishCellLabel.solarTerm(.majorHeat) == "Gran calor")
        #expect(SpanishCellLabel.solarTerm(.startOfSpring) == "Primavera")
        #expect(SpanishCellLabel.solarTerm(.springEquinox) == "Eq. prim.")
    }

    @Test("User-defined names are left as they are")
    func customNames() {
        #expect(DayLabel.festival("Cumpleaños de mamá").cellText(in: .es) == "Cumpleaños de mamá")
    }

    @Test("Other languages show the full text", arguments: [DisplayLanguage.zhHant, .zhHans, .en, .ru])
    func otherLanguagesUnchanged(language: DisplayLanguage) {
        let label = DayLabel.solarTerm(Jieqi.minorHeat.localizedName(in: .es))
        #expect(label.cellText(in: language) == label.text)
        #expect(language.cellScaleFactor(0.7) == 0.7)
        #expect(label.cellOutset(in: language, padding: 4) == 0)
    }

    @Test("The label behind a cell keeps the full name for VoiceOver")
    func fullNameKept() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        // 小暑 2026 begins on July 7 (China time).
        let date = calendar.date(from: DateComponents(year: 2026, month: 7, day: 7, hour: 12))!
        let sources: [any SpecialDaySource] = [
            JieqiSource(timeZone: calendar.timeZone, contentProvider: LocalizedJieqiContentProvider(language: .es))
        ]
        let configuration = CalendarConfiguration(calendar: calendar, specialDaySources: sources)
        let label = CalendarDate(date: date, calendar: calendar)
            .dayLabel(configuration: configuration, language: .es)
        #expect(label?.text == "Calor menor")
        #expect(label?.cellText(in: .es) == "Peq. calor")
    }
}
