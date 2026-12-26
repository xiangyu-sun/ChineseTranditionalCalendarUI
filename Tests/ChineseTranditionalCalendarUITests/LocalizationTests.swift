import Testing
import Foundation
import SwiftUI
import ChineseAstrologyCalendar
@testable import ChineseTranditionalCalendarUI

@Suite("Calendar language")
struct CalendarLanguageTests {

    private let china = TimeZone(secondsFromGMT: 8 * 3600)!

    /// 2023-03-22 is 閏二月初一 of 癸卯年.
    private var leapMonthDay: CalendarDate {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = china
        let date = calendar.date(from: DateComponents(year: 2023, month: 3, day: 22, hour: 12))!
        return CalendarDate(date: date, calendar: calendar)
    }

    @Test("calendarLanguage defaults to Traditional Chinese")
    func defaultsToZhHant() {
        #expect(EnvironmentValues().calendarLanguage == .zhHant)
    }

    @Test("Traditional Chinese output is unchanged")
    func zhHantUnchanged() {
        let day = leapMonthDay
        #expect(day.lunarMonthName == "閏二月")
        #expect(day.lunarMonthName(in: .zhHant) == "閏二月")
        #expect(day.chineseYearMonthDate == "癸卯年閏二月初一")
        #expect(day.chineseYearMonthDate(in: .zhHant) == day.chineseYearMonthDate)
        #expect(day.lunarDayName == "初一")
        #expect(day.lunarDayName(in: .zhHant) == "初一")
    }

    @Test("Simplified Chinese and English differ from Traditional")
    func otherLanguages() {
        let day = leapMonthDay
        #expect(day.lunarMonthName(in: .zhHans) == "闰二月")
        #expect(day.lunarMonthName(in: .en) == "Leap 2nd Month")
        #expect(day.chineseYearMonthDate(in: .zhHans) == "癸卯年闰二月初一")
        for language in [DisplayLanguage.zhHans, .en] {
            #expect(!day.lunarMonthName(in: language).isEmpty)
            #expect(day.lunarMonthName(in: language) != day.lunarMonthName)
            #expect(!day.chineseYearMonthDate(in: language).isEmpty)
            #expect(day.chineseYearMonthDate(in: language) != day.chineseYearMonthDate)
        }
        #expect(day.lunarDayName(in: .en) == "1st")
    }

    @Test("Solar term names follow the language")
    func jieqiNames() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = china
        let date = calendar.date(from: DateComponents(year: 2025, month: 4, day: 4, hour: 12))!
        let day = CalendarDate(date: date, calendar: calendar)
        #expect(day.jieqiName == "清明")
        #expect(day.jieqiName(in: .zhHant) == "清明")
        #expect(day.jieqiName(in: .zhHans) == "清明")
        #expect(day.jieqiName(in: .en) == "Qingming")
    }

    @Test("Day labels carry the requested language")
    func dayLabelLanguage() {
        let day = leapMonthDay
        let config = CalendarConfiguration.default
        #expect(day.dayLabel(configuration: config)?.text == day.dayLabel(configuration: config, language: .zhHant)?.text)
        #expect(day.dayLabel(configuration: config, language: .zhHans)?.text == "闰二月")
        #expect(day.dayLabel(configuration: config, language: .en)?.text == "Leap 2nd Month")
    }

    @Test("Prose converts to Simplified only for zh-Hans")
    func prose() {
        #expect(DisplayLanguage.zhHant.prose("萬事開關") == "萬事開關")
        #expect(DisplayLanguage.en.prose("萬事開關") == "萬事開關")
        #expect(DisplayLanguage.zhHans.prose("萬事開關") == "万事开关")
    }
}

@Suite("Spanish calendar text")
struct SpanishTextTests {

    private static let china = TimeZone(secondsFromGMT: 8 * 3600)!

    private static var gregorian: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = china
        return calendar
    }

    private func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDate {
        let date = Self.gregorian.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
        return CalendarDate(date: date, calendar: Self.gregorian)
    }

    private let usEnglish = Locale(identifier: "en_US")

    @Test("Lunar dates use the library's Spanish names and word order")
    func lunarText() {
        // 閏二月初一 of 癸卯年.
        let leap = day(2023, 3, 22)
        #expect(leap.lunarDayName(in: .es) == "Día 1")
        #expect(leap.lunarMonthName(in: .es) == "2.º mes intercalar")
        #expect(leap.chineseYearMonthDate(in: .es) == "Día 1 del 2.º mes intercalar, año Guǐmǎo")
        #expect(leap.detailTitle(in: .es) == "Día 1 del 2.º mes intercalar")
        #expect(leap.detailTitle(in: .en) == leap.chineseYearMonthDate(in: .en))
        #expect(leap.yearPillarText(in: .es) == "Año Guǐmǎo")
        #expect(leap.dayLabel(configuration: .default, language: .es) == .lunar("2.º mes intercalar"))
    }

    @Test("Solar terms are named in Spanish")
    func solarTerm() {
        #expect(day(2026, 3, 20).jieqiName(in: .es) == "Equinoccio de primavera")
        #expect(day(2026, 3, 20).dayLabel(configuration: .default, language: .es) == .solarTerm("Equinoccio de primavera"))
    }

    @Test("Almanac prose stays Chinese, as in English")
    func prose() {
        #expect(DisplayLanguage.es.prose("萬事開關") == "萬事開關")
    }

    @Test("The zodiac line agrees in gender")
    func zodiacLine() {
        #expect(DisplayLanguage.es.zodiacYearText(.dragon) == "\(Zodiac.dragon.emoji) Año del Dragón")
        #expect(DisplayLanguage.es.zodiacYearText(.rat) == "\(Zodiac.rat.emoji) Año de la Rata")
        #expect(DisplayLanguage.es.zodiacYearText(.snake) == "\(Zodiac.snake.emoji) Año de la Serpiente")
        #expect(DisplayLanguage.es.zodiacYearText(.goat) == "\(Zodiac.goat.emoji) Año de la Cabra")
        #expect(DisplayLanguage.en.zodiacYearText(.rat) == "\(Zodiac.rat.emoji) Year of the Rat")
        #expect(DisplayLanguage.zhHant.zodiacYearText(.rat) == "\(Zodiac.rat.emoji) 鼠年")
        // Every animal's wording matches the library's lunar date.
        for year in 2020...2031 {
            let date = day(year, 7, 1)
            guard let zodiac = date.zodiac, let lunar = date.lunarDate else {
                Issue.record("no lunar date for \(year)")
                continue
            }
            let article = DisplayLanguage.es.zodiacYearText(zodiac).contains(" de la ") ? "de la" : "del"
            #expect(lunar.formatted(.yearZodiacMonthDay, in: .es).contains("año \(article) "))
        }
    }

    @Test("Spanish dates use a Spanish locale whatever the device's is")
    func dates() {
        let date = day(2023, 3, 22)
        #expect(date.gregorianDateText(in: .es, locale: usEnglish) == "22 de marzo de 2023")
        #expect(date.gregorianDateText(in: .en, locale: usEnglish) == "March 22, 2023")
    }

    @Test("A Spanish locale keeps its region; other languages keep the preferred locale")
    func dateLocale() {
        let mexico = Locale(identifier: "es_MX")
        #expect(DisplayLanguage.es.dateLocale(preferring: mexico) == mexico)
        #expect(DisplayLanguage.es.dateLocale(preferring: usEnglish) == Locale(identifier: "es"))
        for language in [DisplayLanguage.zhHant, .zhHans, .en, .ru] {
            #expect(language.dateLocale(preferring: mexico) == mexico)
        }
    }

    @Test("Month headings are Spanish and capitalised")
    func monthNames() {
        let month = CalendarMonth(year: 2026, month: 9, calendar: Self.gregorian)
        #expect(month.title(in: .es, locale: usEnglish) == "Septiembre de 2026")
        #expect(month.abbreviatedName(in: .es, locale: Locale(identifier: "es_ES")) == "Sept")
        #expect(month.accessibilityName(in: .es, locale: usEnglish) == "Septiembre de 2026")
        for language in [DisplayLanguage.zhHant, .zhHans, .en] {
            #expect(month.title(in: language, locale: usEnglish) == month.title)
        }
    }

    @Test("Weekday symbols are Spanish")
    func weekdays() {
        let calendar = Self.gregorian
        #expect(calendar.veryShortWeekdaySymbols(in: .es, locale: usEnglish) == ["D", "L", "M", "X", "J", "V", "S"])
        #expect(calendar.veryShortWeekdaySymbols(in: .en, locale: usEnglish) == calendar.veryShortWeekdaySymbols)
    }

    @Test("Double-hour ranges are two times, without a date")
    func hourRange() {
        let spain = Locale(identifier: "es_ES")
        #expect(Dizhi.zi.hourRangeText(in: .es, locale: spain, calendar: Self.gregorian) == "23:00 – 1:00")
        #expect(Dizhi.wu.hourRangeText(in: .es, locale: spain, calendar: Self.gregorian) == "11:00 – 13:00")
        #expect(Dizhi.hai.hourRangeText(in: .es, locale: spain, calendar: Self.gregorian) == "21:00 – 23:00")
        let britain = Locale(identifier: "en_GB")  // 24-hour clock
        for language in [DisplayLanguage.en, .zhHant, .zhHans] {
            #expect(Dizhi.zi.hourRangeText(in: language, locale: britain, calendar: Self.gregorian) == "23:00 – 1:00")
        }
    }

    @Test("The pillars' spoken summary separates words outside Chinese")
    func pillarsAccessibility() {
        let date = day(2023, 3, 22)
        let hour = Ganzhi(.jia, .zi)
        #expect(FourPillarsView.accessibilityText(for: date, shiZhu: hour, in: .es).hasPrefix("Cuatro Pilares: Año Guǐmǎo, Mes "))
        #expect(FourPillarsView.accessibilityText(for: date, shiZhu: hour, in: .en).hasPrefix("Four Pillars: Year Guǐmǎo, Month "))
        #expect(FourPillarsView.accessibilityText(for: date, shiZhu: hour, in: .zhHant).hasPrefix("四柱: 年癸卯, 月"))
        #expect(FourPillarsView.accessibilityText(for: date, shiZhu: hour, in: .zhHant).hasSuffix("時甲子"))
        let noHour = FourPillarsView.accessibilityText(for: date, shiZhu: nil, in: .zhHant)
        #expect(noHour.hasPrefix("三柱: 年癸卯, 月"))
        #expect(!noHour.contains("時"))
    }
}

@Suite("String table")
struct StringTableTests {

    private struct Catalog: Decodable {
        struct Entry: Decodable {
            struct Localization: Decodable {
                struct Unit: Decodable { let state: String; let value: String }
                let stringUnit: Unit
            }
            let localizations: [String: Localization]
        }
        let sourceLanguage: String
        let strings: [String: Entry]
    }

    private func loadCatalog() throws -> Catalog {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/ChineseTranditionalCalendarUI/Resources/Localizable.xcstrings")
        return try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: url))
    }

    private func placeholders(_ text: String) -> [String] {
        text.matches(of: /%\d\$@/).map { String($0.output) }.sorted()
    }

    private static let languages: [(String, DisplayLanguage)] =
        [("zh-Hant", .zhHant), ("zh-Hans", .zhHans), ("en", .en), ("es", .es)]

    @Test("Every key has zh-Hant, zh-Hans, en and es values with matching placeholders")
    func catalogIsComplete() throws {
        let catalog = try loadCatalog()
        #expect(catalog.sourceLanguage == "en")
        #expect(!catalog.strings.isEmpty)
        for (key, entry) in catalog.strings {
            for (locale, _) in Self.languages {
                let unit = try #require(entry.localizations[locale], "\(key) lacks \(locale)").stringUnit
                #expect(unit.state == "translated", "\(key) \(locale)")
                #expect(!unit.value.isEmpty, "\(key) \(locale)")
                #expect(placeholders(unit.value) == placeholders(key), "\(key) \(locale)")
            }
        }
    }

    @Test("The bundled table resolves each key per language")
    func bundledLookups() throws {
        let catalog = try loadCatalog()
        for (key, entry) in catalog.strings {
            for (locale, language) in Self.languages {
                let expected = try #require(entry.localizations[locale]).stringUnit.value
                let filled = expected.replacing(/%\d\$@/, with: "X")
                #expect(language.string(key, "X", "X", "X", "X") == filled, "\(key) \(locale)")
            }
        }
    }

    @Test("English and Spanish values contain no Chinese")
    func latinValuesHaveNoHan() throws {
        for (key, entry) in try loadCatalog().strings {
            for locale in ["en", "es"] {
                let value = try #require(entry.localizations[locale]).stringUnit.value
                #expect(!value.contains(/\p{Han}/), "\(key) \(locale)")
            }
        }
    }

    @Test("Spanish resolves through the bundled table")
    func spanishSpotChecks() {
        let es = DisplayLanguage.es
        #expect(CalendarTab.allCases.map { $0.label(in: es) } == ["Mes", "Semana", "Año"])
        #expect(es.string("Today") == "Hoy")
        #expect(es.string("宜") == "Favorable")
        #expect(es.string("忌") == "Evitar")
        #expect(es.string("建除十二神") == "Doce Dioses")
        #expect(es.string("%1$@年", "Jiǎchén") == "Año Jiǎchén")
        #expect(es.string("%1$@時", "Zǐ") == "Hora Zǐ")
        #expect(es.string("%1$@時", Dizhi.zi.localizedName(in: es)) == Dizhi.zi.localizedHourName(in: es))
        #expect(es.string("月相: %1$@, %2$@", "Luna llena", "Día 15") == "Fase lunar: Luna llena, Día 15")
    }

    @Test("Russian, which the table does not carry, falls back to English")
    func russianFallsBack() {
        #expect(DisplayLanguage.ru.string("Month") == "Month")
    }

    @Test("Traditional Chinese keeps the key text")
    func zhHantMatchesKey() throws {
        let catalog = try loadCatalog()
        for (key, entry) in catalog.strings where key.unicodeScalars.contains(where: { $0.value > 0x2E80 }) {
            #expect(entry.localizations["zh-Hant"]?.stringUnit.value == key)
        }
    }
}
