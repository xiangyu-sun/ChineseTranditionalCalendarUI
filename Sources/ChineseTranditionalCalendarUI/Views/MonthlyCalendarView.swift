import SwiftUI
import ChineseAstrologyCalendar

/// A monthly calendar grid with Chinese traditional calendar annotations.
///
/// Displays a 7-column grid with Gregorian dates, lunar day names, and solar term indicators.
/// Supports swipe gestures for month navigation.
///
/// ## Usage
/// ```swift
/// @State var viewModel = MonthlyCalendarViewModel()
///
/// MonthlyCalendarView(viewModel: viewModel)
/// ```
public struct MonthlyCalendarView: View {

    @Bindable var viewModel: MonthlyCalendarViewModel

    public init(viewModel: MonthlyCalendarViewModel) {
        self.viewModel = viewModel
    }

    @Environment(\.calendarTheme) private var theme
    @Environment(\.calendarLanguage) private var language
    @Environment(\.locale) private var locale

    public var body: some View {
        VStack(spacing: 8) {
            MonthHeaderView(
                month: viewModel.currentMonth,
                onPrevious: viewModel.goToPreviousMonth,
                onNext: viewModel.goToNextMonth,
                onToday: viewModel.goToToday
            )

            WeekdayHeaderView(calendar: viewModel.currentMonth.calendar)

            if theme.pageStyle == .almanac {
                AlmanacPageTurner(page: viewModel.currentMonth) { old, new in
                    old.firstDayOfMonth < new.firstDayOfMonth
                } content: { month in
                    MonthGridView(viewModel: viewModel, month: month)
                }
            } else {
                MonthGridView(viewModel: viewModel, month: viewModel.currentMonth)
            }
        }
        .almanacFramed(margin: 8)
        .adaptiveCalendarColumns(baseTheme: theme)
        .background { CalendarPageBackground() }
        .gesture(swipeGesture)
        .animation(.easeInOut(duration: 0.2), value: viewModel.currentMonth)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(language.string("Monthly calendar, %1$@", viewModel.currentMonth.title(in: language, locale: locale)))
    }

    // MARK: - Swipe Gesture

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 50)
            .onEnded { value in
                if value.translation.width < -50 {
                    viewModel.goToNextMonth()
                } else if value.translation.width > 50 {
                    viewModel.goToPreviousMonth()
                }
            }
    }
}

// MARK: - MonthGridView

/// The 7-column day grid, split out into its own view (rather than a computed
/// property on `MonthlyCalendarView`) so it reads `calendarTheme` fresh from
/// its own environment — matching `WeekdayHeaderView` and `DayCellView`. That's
/// what lets `.adaptiveCalendarColumns` (applied on an ancestor) reach it.
private struct MonthGridView: View {
    @Bindable var viewModel: MonthlyCalendarViewModel
    let month: CalendarMonth

    @Environment(\.calendarTheme) private var theme

    var body: some View {
        let gridDates = month.gridDates
        let usedCells = month.leadingSpaces + month.days.count
        let columns = Array(repeating: GridItem(.flexible(), spacing: theme.columnSpacing), count: 7)

        LazyVGrid(columns: columns, spacing: theme.rowSpacing) {
            ForEach(Array(gridDates.enumerated()), id: \.offset) { index, calDate in
                Group {
                    if let calDate {
                        Button {
                            viewModel.select(calDate)
                        } label: {
                            DayCellView(
                                calendarDate: calDate,
                                isSelected: calDate == viewModel.selectedDate,
                                configuration: viewModel.configuration
                            )
                            // A `.plain` button only hit-tests opaque content, and an
                            // unselected cell's background is clear — without this,
                            // clicks between the day number and lunar day (or anywhere
                            // else in the cell) do nothing on macOS.
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear
                            .frame(minHeight: 44)
                    }
                }
                .overlay(alignment: .top) {
                    // One rule above each row but the first and any empty last one.
                    if theme.pageStyle == .almanac, index >= 7, index / 7 * 7 < usedCells {
                        theme.ruleColor
                            .frame(height: 0.75)
                            .padding(.horizontal, -theme.columnSpacing / 2)
                            .offset(y: -theme.rowSpacing / 2)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .padding(.horizontal, theme.pageStyle == .almanac ? 6 : nil)
    }
}

#Preview("Default") {
    @Previewable @State var vm = MonthlyCalendarViewModel()
    MonthlyCalendarView(viewModel: vm)
}

#Preview("Minimal config") {
    @Previewable @State var vm = MonthlyCalendarViewModel(configuration: .minimal)
    MonthlyCalendarView(viewModel: vm)
}

#Preview("Traditional theme") {
    @Previewable @State var vm = MonthlyCalendarViewModel()
    MonthlyCalendarView(viewModel: vm)
        .calendarTheme(.traditional)
}
