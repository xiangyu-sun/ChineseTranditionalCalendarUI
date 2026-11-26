import SwiftUI
import ChineseAstrologyCalendar

/// A single day cell in the monthly calendar grid.
///
/// Displays the Gregorian day number, lunar day name, and optional solar term badge.
/// Highlights today and the selected date.
public struct DayCellView: View {

    let calendarDate: CalendarDate
    let isSelected: Bool
    let configuration: CalendarConfiguration
    let today: Date

    @Environment(\.calendarTheme) private var theme
    @Environment(\.calendarLanguage) private var language

    public init(
        calendarDate: CalendarDate,
        isSelected: Bool = false,
        configuration: CalendarConfiguration = .default,
        today: Date = Date()
    ) {
        self.calendarDate = calendarDate
        self.isSelected = isSelected
        self.configuration = configuration
        self.today = today
    }

    /// Whether this cell is "today", relative to the supplied `today` date rather
    /// than the system clock. Widgets must pass their timeline entry's date here:
    /// WidgetKit renders every future entry's view at delivery time, so a
    /// `Date()`/`isDateInToday` check would freeze "today" to the render date and
    /// highlight the wrong cell once a future entry is displayed.
    private var isToday: Bool {
        Calendar.current.isDate(calendarDate.date, inSameDayAs: today)
    }

    public var body: some View {
        VStack(spacing: 2) {
            // Gregorian day number
            Text("\(calendarDate.dayOfMonth)")
                .font(theme.dayNumberFont)
                .foregroundStyle(dayNumberColor)

            // Festival, solar term or lunar day
            if let label {
                Text(label.cellText(in: language))
                    .font(theme.lunarDayFont)
                    .foregroundStyle(labelColor(label))
                    .lineLimit(1)
                    .minimumScaleFactor(language.cellScaleFactor(0.7))
                    .padding(.horizontal, -label.cellOutset(in: language, padding: theme.cellPadding))
            }
        }
        .padding(theme.cellPadding)
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(cellBackground)
        .clipShape(.rect(cornerRadius: 8))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Private

    private var label: DayLabel? {
        calendarDate.dayLabel(configuration: configuration, language: language)
    }

    private func labelColor(_ label: DayLabel) -> Color {
        switch label {
        case .festival: theme.festivalColor
        case .solarTerm: theme.solarTermColor
        case .lunar: theme.secondaryTextColor
        }
    }

    private var dayNumberColor: Color {
        if isToday {
            return theme.accentColor
        }
        if calendarDate.isWeekend {
            return theme.weekendColor
        }
        return theme.primaryTextColor
    }

    private var cellBackground: some ShapeStyle {
        if isSelected {
            return AnyShapeStyle(theme.accentColor.opacity(0.15))
        }
        if isToday {
            return AnyShapeStyle(theme.accentColor.opacity(0.08))
        }
        return AnyShapeStyle(.clear)
    }

    private var accessibilityLabel: String {
        var parts = ["\(calendarDate.dayOfMonth)"]
        if let name = calendarDate.lunarDay?.localizedName(in: language) {
            parts.append(name)
        }
        if let label, label.text != calendarDate.lunarDay?.localizedName(in: language) {
            parts.append(label.text)
        }
        if isToday {
            parts.append(language.string("Today"))
        }
        return parts.joined(separator: ", ")
    }
}

#Preview("Day states") {
    let today = CalendarDate(date: .now)
    let past = CalendarDate(
        date: Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 15))!
    )
    // Spring Equinox 2026 — likely a solar term start
    let termDay = CalendarDate(
        date: Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 20))!
    )
    return HStack(spacing: 4) {
        DayCellView(calendarDate: past)
        DayCellView(calendarDate: today, isSelected: true)
        DayCellView(calendarDate: termDay)
    }
    .padding()
}

#Preview("Traditional theme") {
    DayCellView(calendarDate: CalendarDate(date: .now), isSelected: true)
        .padding()
        .calendarTheme(.traditional)
}
