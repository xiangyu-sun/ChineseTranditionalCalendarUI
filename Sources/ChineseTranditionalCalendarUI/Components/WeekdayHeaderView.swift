import SwiftUI
import ChineseAstrologyCalendar

/// Row of weekday abbreviation headers (Sun, Mon, … Sat).
/// Rotates to respect `calendar.firstWeekday`.
public struct WeekdayHeaderView: View {

    @Environment(\.calendarTheme) private var theme
    @Environment(\.calendarLanguage) private var language
    @Environment(\.locale) private var locale

    private let calendar: Calendar
    private let weekendIndices: Set<Int>

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
        let offset = calendar.firstWeekday - 1
        // After rotation: Sunday was at original index 0, Saturday at 6.
        let sunIndex = (7 - offset) % 7
        let satIndex = (6 + 7 - offset) % 7
        weekendIndices = [sunIndex, satIndex]
    }

    /// The weekday symbols in `language`, starting at the calendar's first weekday.
    private var symbols: [String] {
        let all = calendar.veryShortWeekdaySymbols(in: language, locale: locale)
        let offset = calendar.firstWeekday - 1
        return Array(all[offset...] + all[..<offset])
    }

    public var body: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: theme.columnSpacing), count: 7),
            spacing: 0
        ) {
            ForEach(Array(symbols.enumerated()), id: \.offset) { index, symbol in
                Text(symbol)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(weekendIndices.contains(index) ? theme.weekendColor : theme.secondaryTextColor)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, theme.pageStyle == .almanac ? 6 : nil)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(language.string("Weekday headers"))
    }
}

#Preview("Sunday start") {
    WeekdayHeaderView()
}

#Preview("Monday start") {
    var cal = Calendar.current
    cal.firstWeekday = 2
    return WeekdayHeaderView(calendar: cal)
}
