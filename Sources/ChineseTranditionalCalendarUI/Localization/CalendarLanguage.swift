import SwiftUI
import ChineseAstrologyCalendar

// MARK: - Environment

extension EnvironmentValues {

    /// The language the calendar views render library names and UI strings in.
    ///
    /// Defaults to `.zhHant`, which reproduces the package's original output.
    /// Set it with `.environment(\.calendarLanguage, .zhHans)`.
    @Entry public var calendarLanguage: DisplayLanguage = .zhHant
}

// MARK: - UI strings

extension DisplayLanguage {

    /// The UI string for `key` in this language, from the package's string table.
    ///
    /// Languages the table does not carry (`ru`) fall back to English.
    /// `args` fill the key's positional specifiers (`%1$@`, `%2$@`).
    func string(_ key: String, _ args: CVarArg...) -> String {
        let format = Self.tableBundle(for: self).localizedString(forKey: key, value: key, table: nil)
        guard !args.isEmpty else { return format }
        return String(format: format, locale: Locale(identifier: identifier), arguments: args)
    }

    private static func tableBundle(for language: DisplayLanguage) -> Bundle {
        let name: String
        switch language {
        case .zhHant: name = "zh-Hant"
        case .zhHans: name = "zh-Hans"
        case .es: name = "es"
        default: name = "en"
        }
        guard let path = Bundle.module.path(forResource: name, ofType: "lproj"),
              let bundle = Bundle(path: path)
        else { return Bundle.module }
        return bundle
    }

    /// Whether this is Traditional or Simplified Chinese.
    var isChinese: Bool { self == .zhHant || self == .zhHans }

    /// The locale Gregorian dates and weekday symbols are formatted in, given
    /// the `preferred` one (the view's `\.locale`).
    ///
    /// Spanish follows the language: `preferred` when it is already Spanish, so
    /// its region is kept, else plain `es`. Every other language keeps
    /// `preferred`.
    func dateLocale(preferring preferred: Locale) -> Locale {
        guard self == .es else { return preferred }
        return preferred.language.languageCode == .spanish ? preferred : Locale(identifier: identifier)
    }

    /// The zodiac year line ("🐉 甲辰龙年" style: emoji, then the animal's year).
    func zodiacYearText(_ zodiac: Zodiac) -> String {
        // Spanish says "del Dragón" but "de la Rata": the name carries a gender.
        let isFeminine = self == .es && [Zodiac.rat, .snake, .goat].contains(zodiac)
        let key = isFeminine ? "%1$@ Year of the %2$@ (feminine)" : "%1$@ %2$@年"
        return string(key, zodiac.emoji, zodiac.localizedName(in: self))
    }

    /// Long-form almanac prose that exists in Traditional Chinese only.
    ///
    /// Simplified Chinese gets an ICU conversion; every other language shows
    /// the Traditional text unchanged.
    func prose(_ traditional: String) -> String {
        guard self == .zhHans else { return traditional }
        return traditional.applyingTransform(StringTransform("Hant-Hans"), reverse: false) ?? traditional
    }
}

// MARK: - Language-aware date text

extension CalendarDate {

    /// Name of the lunar day in `language` ("初一", or "1st" in English).
    public func lunarDayName(in language: DisplayLanguage) -> String {
        lunarDay?.localizedName(in: language) ?? ""
    }

    /// Name of the lunar month in `language` ("正月", "闰四月", "Leap 4th Month").
    public func lunarMonthName(in language: DisplayLanguage) -> String {
        lunarMonth?.localizedName(in: language) ?? lunarDayName(in: language)
    }

    /// Full lunar date such as "甲辰年三月初一" in `language`.
    public func chineseYearMonthDate(in language: DisplayLanguage) -> String {
        lunarDate?.formatted(.yearMonthDay, in: language) ?? ""
    }

    /// Name of the solar term starting on this date in `language`, or nil.
    public func jieqiName(in language: DisplayLanguage) -> String? {
        jieqi?.localizedName(in: language)
    }

    /// The year pillar with its 年 suffix ("甲辰年"), "Jiǎchén year" in English,
    /// or "Año Jiǎchén" in Spanish.
    func yearPillarText(in language: DisplayLanguage) -> String? {
        nianZhu.map { language.string("%1$@年", $0.localizedName(in: language)) }
    }

    /// The long Gregorian date ("March 15, 2026", "15 de marzo de 2026") of
    /// this value's own calendar day.
    func gregorianDateText(in language: DisplayLanguage, locale: Locale) -> String {
        var style = Date.FormatStyle.dateTime.day().month(.wide).year()
            .locale(language.dateLocale(preferring: locale))
        style.timeZone = timeZone
        return date.formatted(style)
    }

    /// Navigation title of the day detail sheet. Spanish drops the year, which
    /// the sheet repeats below, so the title is not truncated.
    func detailTitle(in language: DisplayLanguage) -> String {
        guard language == .es else { return chineseYearMonthDate(in: language) }
        return lunarDate?.formatted(.monthDay, in: language) ?? ""
    }

    /// Lunar month name on 初一, else the lunar day name.
    func lunarDisplayText(in language: DisplayLanguage) -> String {
        isFirstOfLunarMonth ? lunarMonthName(in: language) : lunarDayName(in: language)
    }
}

// MARK: - Language-aware calendar text

extension Calendar {

    /// Very short weekday symbols in `language`, Sunday first.
    func veryShortWeekdaySymbols(in language: DisplayLanguage, locale: Locale) -> [String] {
        guard language == .es else { return veryShortWeekdaySymbols }
        var localized = self
        localized.locale = language.dateLocale(preferring: locale)
        // The standalone forms are capitalised in every Spanish region.
        return localized.veryShortStandaloneWeekdaySymbols
    }
}

extension Dizhi {

    /// The clock range of this double hour. Spanish is formatted here, as two
    /// times, because the library formats in the device locale only.
    func hourRangeText(in language: DisplayLanguage, locale: Locale, calendar: Calendar = .current) -> String? {
        guard language == .es else { return formattedHourRange }
        // 子時 (raw value 1) starts at 23:00, each later branch two hours on.
        let startHour = (rawValue * 2 + 21) % 24
        guard let start = calendar.date(bySettingHour: startHour, minute: 0, second: 0, of: .now),
              let end = calendar.date(byAdding: .hour, value: 2, to: start)
        else { return nil }
        let style = Date.FormatStyle(
            date: .omitted,
            time: .shortened,
            locale: language.dateLocale(preferring: locale),
            calendar: calendar,
            timeZone: calendar.timeZone
        )
        return "\(start.formatted(style)) – \(end.formatted(style))"
    }
}
