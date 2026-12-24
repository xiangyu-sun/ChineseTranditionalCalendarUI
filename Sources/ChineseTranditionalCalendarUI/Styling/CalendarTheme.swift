import SwiftUI

/// Theme for customizing calendar appearance.
///
/// Provides colors, fonts, and spacing that views use for rendering.
/// Passed through the SwiftUI environment.
public struct CalendarTheme: Sendable {

    // MARK: - Page Style

    /// How the calendar page is drawn, beyond its colors and fonts.
    public enum PageStyle: Sendable {
        /// Flat, on `backgroundColor`.
        case plain
        /// Like a printed tear-off almanac (老黃曆): paper texture, a red header
        /// band, ruled rows, heavy numerals, a seal on the selected day, and a
        /// page that tears off when the month changes.
        case almanac
    }

    /// How the calendar page is drawn.
    public var pageStyle: PageStyle

    // MARK: - Colors

    /// Primary text color for day numbers.
    public var primaryTextColor: Color

    /// Secondary text color for lunar dates and labels.
    public var secondaryTextColor: Color

    /// Accent color for today indicator and selection.
    public var accentColor: Color

    /// Background color for the calendar.
    public var backgroundColor: Color

    /// Color for weekend day numbers.
    public var weekendColor: Color

    /// Color for weekday day numbers. `nil` uses `primaryTextColor`.
    public var weekdayColor: Color?

    /// Color for solar term badges.
    public var solarTermColor: Color

    /// Color for festivals and other named days from
    /// ``CalendarConfiguration/specialDaySources``.
    public var festivalColor: Color

    /// Color for auspicious indicators (黄道).
    public var auspiciousColor: Color

    /// Color for inauspicious indicators (黑道).
    public var inauspiciousColor: Color

    /// The seal on the selected day. Used by the almanac page style.
    public var selectionColor: Color

    /// Text on `selectionColor`. Used by the almanac page style.
    public var selectedTextColor: Color

    /// The rules between rows. Used by the almanac page style.
    public var ruleColor: Color

    /// The header band and page frame. Used by the almanac page style.
    public var headerBackgroundColor: Color

    /// Text and buttons on the header band. Used by the almanac page style.
    public var headerTextColor: Color

    // MARK: - Fonts

    /// Font for Gregorian day numbers.
    public var dayNumberFont: Font

    /// Font for lunar day text.
    public var lunarDayFont: Font

    /// Font for header titles.
    public var headerFont: Font

    // MARK: - Spacing

    /// Vertical spacing between rows in the grid.
    public var rowSpacing: CGFloat

    /// Horizontal spacing between columns.
    public var columnSpacing: CGFloat

    /// Padding inside each day cell.
    public var cellPadding: CGFloat

    // MARK: - Init

    public init(
        primaryTextColor: Color = .primary,
        secondaryTextColor: Color = .secondary,
        accentColor: Color = .red,
        backgroundColor: Color = .clear,
        weekendColor: Color = .red.opacity(0.7),
        solarTermColor: Color = .green,
        festivalColor: Color = .orange,
        auspiciousColor: Color = .yellow,
        inauspiciousColor: Color = .gray,
        dayNumberFont: Font = .body,
        lunarDayFont: Font = .caption,
        headerFont: Font = .headline,
        rowSpacing: CGFloat = 4,
        columnSpacing: CGFloat = 0,
        cellPadding: CGFloat = 4,
        pageStyle: PageStyle = .plain,
        weekdayColor: Color? = nil,
        selectionColor: Color = .red,
        selectedTextColor: Color = .white,
        ruleColor: Color = .gray.opacity(0.3),
        headerBackgroundColor: Color = .red,
        headerTextColor: Color = .white
    ) {
        self.primaryTextColor = primaryTextColor
        self.secondaryTextColor = secondaryTextColor
        self.accentColor = accentColor
        self.backgroundColor = backgroundColor
        self.weekendColor = weekendColor
        self.solarTermColor = solarTermColor
        self.festivalColor = festivalColor
        self.auspiciousColor = auspiciousColor
        self.inauspiciousColor = inauspiciousColor
        self.dayNumberFont = dayNumberFont
        self.lunarDayFont = lunarDayFont
        self.headerFont = headerFont
        self.rowSpacing = rowSpacing
        self.columnSpacing = columnSpacing
        self.cellPadding = cellPadding
        self.pageStyle = pageStyle
        self.weekdayColor = weekdayColor
        self.selectionColor = selectionColor
        self.selectedTextColor = selectedTextColor
        self.ruleColor = ruleColor
        self.headerBackgroundColor = headerBackgroundColor
        self.headerTextColor = headerTextColor
    }

    /// The default theme.
    public static let `default` = CalendarTheme()

    /// A printed almanac (老黃曆): green weekdays and red weekends on newsprint.
    public static let traditional = CalendarTheme(
        primaryTextColor: AlmanacPalette.ink.color,
        secondaryTextColor: AlmanacPalette.fadedInk.color,
        accentColor: AlmanacPalette.red.color,
        backgroundColor: AlmanacPalette.paper.color,
        weekendColor: AlmanacPalette.red.color,
        solarTermColor: AlmanacPalette.green.color,
        festivalColor: AlmanacPalette.red.color,
        // 宜 in red and 忌 in black, as almanacs print them.
        auspiciousColor: AlmanacPalette.red.color,
        inauspiciousColor: AlmanacPalette.ink.color,
        dayNumberFont: .body.weight(.medium),
        lunarDayFont: .caption,
        headerFont: .title3.weight(.bold),
        rowSpacing: 6,
        columnSpacing: 2,
        cellPadding: 6,
        pageStyle: .almanac,
        weekdayColor: AlmanacPalette.green.color,
        selectionColor: AlmanacPalette.seal.color,
        selectedTextColor: AlmanacPalette.bandText.color,
        ruleColor: AlmanacPalette.rule.color,
        headerBackgroundColor: AlmanacPalette.band.color,
        headerTextColor: AlmanacPalette.bandText.color
    )
}

extension CalendarTheme {
    /// The color of a day number that is neither selected nor today.
    func dayColor(isWeekend: Bool) -> Color {
        isWeekend ? weekendColor : weekdayColor ?? primaryTextColor
    }
}

// MARK: - Environment Key

public extension EnvironmentValues {
    /// The current calendar theme.
    @Entry var calendarTheme: CalendarTheme = .default
}

public extension View {
    /// Applies a custom calendar theme to this view and its descendants.
    func calendarTheme(_ theme: CalendarTheme) -> some View {
        environment(\.calendarTheme, theme)
    }
}
