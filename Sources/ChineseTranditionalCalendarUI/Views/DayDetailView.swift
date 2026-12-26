import SwiftUI
import ChineseAstrologyCalendar

/// Full almanac detail view for a single date.
///
/// Shows Chinese date header, Four Pillars, Twelve Gods (宜/忌),
/// solar term details, moon phase, and Lunar Mansion.
///
/// ## Usage
/// ```swift
/// DayDetailView(calendarDate: calendarDate)
/// ```
public struct DayDetailView: View {

    let calendarDate: CalendarDate
    let configuration: CalendarConfiguration

    @Environment(\.calendarTheme) private var theme
    @Environment(\.calendarLanguage) private var language
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .largeTitle) private var numeralSize: CGFloat = 132

    public init(
        calendarDate: CalendarDate,
        configuration: CalendarConfiguration = .default
    ) {
        self.calendarDate = calendarDate
        self.configuration = configuration
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if theme.pageStyle == .almanac {
                    almanacDateHeader
                } else {
                    dateHeader
                    Divider()
                }

                if configuration.showFourPillars {
                    FourPillarsView(calendarDate: calendarDate)
                    Divider()
                }

                if configuration.showTwelveGods {
                    TwelveGodsView(calendarDate: calendarDate)
                    Divider()
                }

                if let jieqi = calendarDate.jieqi, configuration.showSolarTerms {
                    JieqiDetailView(jieqi: jieqi)
                    Divider()
                }

                if configuration.showMoonPhase {
                    MoonPhaseView(calendarDate: calendarDate)
                    Divider()
                }

                if configuration.showLunarMansion {
                    LunarMansionView(calendarDate: calendarDate)
                }

                if configuration.showShichen {
                    TimelineView(.everyMinute) { context in
                        if let shichen = calendarDate.shichen(at: context.date) {
                            VStack(alignment: .leading, spacing: 16) {
                                Divider()
                                shichenSection(shichen)
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background { CalendarPageBackground().ignoresSafeArea() }
    }

    // MARK: - Date Header

    private var dateHeader: some View {
        VStack(spacing: 4) {
            // Gregorian date
            Text(calendarDate.gregorianDateText(in: language, locale: locale))
                .font(.title2)
                .bold()

            // Chinese calendar date
            Text(calendarDate.chineseYearMonthDate(in: language))
                .font(.headline)
                .foregroundStyle(theme.secondaryTextColor)

            // Zodiac
            if let zodiac = calendarDate.zodiac {
                Text(language.zodiacYearText(zodiac))
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryTextColor)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(language.string("Date")): \(calendarDate.gregorianDateText(in: language, locale: locale)), \(calendarDate.chineseYearMonthDate(in: language))")
    }

    /// The date as a tear-off almanac prints it: one very large numeral, in red
    /// for weekends and green otherwise.
    private var almanacDateHeader: some View {
        VStack(spacing: 4) {
            Text(calendarDate.gregorianDateText(in: language, locale: locale))
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .calendarHeaderStyle()

            Text(verbatim: "\(calendarDate.dayOfMonth)")
                .font(.system(size: numeralSize, weight: .black))
                .fontWidth(.condensed)
                .foregroundStyle(theme.dayColor(isWeekend: calendarDate.isWeekend))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .almanacInk(fontSize: 132, relativeTo: .largeTitle)
                .padding(.vertical, -numeralSize * 0.08)

            Text(calendarDate.chineseYearMonthDate(in: language))
                .almanacDisplay(.title3, weight: .bold, design: .serif)
                .foregroundStyle(theme.dayColor(isWeekend: calendarDate.isWeekend))
                .multilineTextAlignment(.center)

            if let zodiac = calendarDate.zodiac {
                Text(language.zodiacYearText(zodiac))
                    .font(.subheadline)
                    .foregroundStyle(theme.secondaryTextColor)
            }
        }
        .padding(.bottom, 10)
        .almanacFramed()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(language.string("Date")): \(calendarDate.gregorianDateText(in: language, locale: locale)), \(calendarDate.chineseYearMonthDate(in: language))")
    }

    // MARK: - Shichen Section

    @ViewBuilder
    private func shichenSection(_ shichen: Shichen) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(language.string("時辰"), systemImage: "clock.circle")
                .font(.subheadline)
                .fontWeight(.semibold)

            HStack(spacing: 12) {
                VStack(spacing: 4) {
                    Text(language.string("%1$@時", shichen.dizhi.localizedName(in: language)))
                        .almanacDisplay(.title3, weight: .bold)
                    Text(language.prose(shichen.dizhi.aliasName))
                        .font(.caption)
                        .foregroundStyle(theme.secondaryTextColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    if let hourRange = shichen.dizhi.hourRangeText(in: language, locale: locale) {
                        Text(hourRange)
                            .font(.caption)
                    }
                    Text(language.string("刻: %1$@", shichen.localizedKeSpellOut(in: language)))
                        .font(.caption)
                        .foregroundStyle(theme.secondaryTextColor)
                    Text(language.string("經絡: %1$@", language.prose(shichen.dizhi.organReference)))
                        .font(.caption)
                        .foregroundStyle(theme.secondaryTextColor)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(language.string("時辰: %1$@, %2$@", language.string("%1$@時", shichen.dizhi.localizedName(in: language)), language.prose(shichen.dizhi.aliasName)))
    }
}

#Preview("Default config") {
    DayDetailView(calendarDate: CalendarDate(date: .now))
}

#Preview("Minimal config") {
    DayDetailView(
        calendarDate: CalendarDate(date: .now),
        configuration: .minimal
    )
}

#Preview("Traditional theme") {
    DayDetailView(calendarDate: CalendarDate(date: .now))
        .calendarTheme(.traditional)
}
