import SwiftUI
import ChineseAstrologyCalendar

/// A compact horizontal scrollable week strip.
///
/// Shows 7 days in a horizontal row with the selected day highlighted.
/// Supports swipe navigation between weeks.
public struct WeekStripView: View {

    @Bindable var viewModel: MonthlyCalendarViewModel

    @Environment(\.calendarTheme) private var theme
    @Environment(\.calendarLanguage) private var language
    @Environment(\.locale) private var locale

    public init(viewModel: MonthlyCalendarViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(spacing: 8) {
            weekdayLabels

            HStack(spacing: 4) {
                ForEach(currentWeekDates) { calDate in
                    Button {
                        viewModel.select(calDate)
                    } label: {
                        weekDayCell(calDate)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            .gesture(swipeGesture)
            .animation(.easeInOut(duration: 0.2), value: referenceDate)
        }
    }

    private var isAlmanac: Bool { theme.pageStyle == .almanac }

    // MARK: - Week Dates

    /// The 7 dates of the current week based on the selected date or the displayed month's first day.
    private var currentWeekDates: [CalendarDate] {
        let calendar = viewModel.currentMonth.calendar
        let anchor = viewModel.selectedDate?.date ?? viewModel.currentMonth.firstDayOfMonth
        guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: anchor) else {
            return []
        }
        return (0..<7).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: weekInterval.start) else {
                return nil
            }
            return CalendarDate(date: date, calendar: calendar)
        }
    }

    private var referenceDate: Date {
        viewModel.selectedDate?.date ?? viewModel.currentMonth.firstDayOfMonth
    }

    // MARK: - Sub-views

    private var weekdayLabels: some View {
        HStack(spacing: 4) {
            ForEach(
                Array(viewModel.currentMonth.calendar
                    .veryShortWeekdaySymbols(in: language, locale: locale)
                    .enumerated()),
                id: \.offset
            ) { index, symbol in
                Text(symbol)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundStyle(
                        (index == 0 || index == 6) ? theme.weekendColor : theme.secondaryTextColor
                    )
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private func weekDayCell(_ calDate: CalendarDate) -> some View {
        let isSelected = calDate == viewModel.selectedDate
        VStack(spacing: 2) {
            Text("\(calDate.dayOfMonth)")
                .font(.callout)
                .fontWeight(isAlmanac ? .heavy : isSelected ? .bold : .regular)
                .fontWidth(isAlmanac ? .condensed : nil)
                .foregroundStyle(dayColor(calDate, isSelected: isSelected))

            if let label = calDate.dayLabel(
                configuration: viewModel.configuration,
                lunarText: calDate.lunarDayName(in: language),
                language: language
            ) {
                Text(label.cellText(in: language))
                    .font(.caption2)
                    .foregroundStyle(isAlmanac && isSelected ? theme.selectedTextColor : labelColor(label))
                    .lineLimit(1)
                    .minimumScaleFactor(language.cellScaleFactor(0.5))
            }
        }
        .padding(.vertical, isAlmanac ? 6 : 0)
        .frame(maxWidth: .infinity, minHeight: 40)
        .background {
            if isAlmanac {
                AlmanacDayMark(isSelected: isSelected, isToday: calDate.isToday, seed: calDate.dayOfMonth)
            }
        }
        .background(
            isSelected && !isAlmanac
                ? AnyShapeStyle(theme.accentColor.opacity(0.15))
                : AnyShapeStyle(.clear),
            in: RoundedRectangle(cornerRadius: 8)
        )
        .overlay {
            if calDate.isToday && !isSelected && !isAlmanac {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(theme.accentColor.opacity(0.5), lineWidth: 1)
            }
        }
        .accessibilityLabel("\(calDate.dayOfMonth), \(calDate.lunarDayName(in: language))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func labelColor(_ label: DayLabel) -> Color {
        switch label {
        case .festival: theme.festivalColor
        case .solarTerm: theme.solarTermColor
        case .lunar: theme.secondaryTextColor
        }
    }

    private func dayColor(_ calDate: CalendarDate, isSelected: Bool) -> Color {
        if isSelected { return isAlmanac ? theme.selectedTextColor : theme.accentColor }
        if calDate.isToday { return theme.accentColor }
        return theme.dayColor(isWeekend: calDate.isWeekend)
    }

    // MARK: - Gesture

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 50)
            .onEnded { value in
                let calendar = viewModel.currentMonth.calendar
                let anchor = viewModel.selectedDate?.date ?? viewModel.currentMonth.firstDayOfMonth
                if value.translation.width < -50 {
                    if let next = calendar.date(byAdding: .weekOfYear, value: 1, to: anchor) {
                        viewModel.navigate(to: next)
                        viewModel.select(CalendarDate(date: next, calendar: calendar))
                    }
                } else if value.translation.width > 50 {
                    if let prev = calendar.date(byAdding: .weekOfYear, value: -1, to: anchor) {
                        viewModel.navigate(to: prev)
                        viewModel.select(CalendarDate(date: prev, calendar: calendar))
                    }
                }
            }
    }
}

#Preview {
    @Previewable @State var vm = MonthlyCalendarViewModel()
    WeekStripView(viewModel: vm)
        .padding()
}
