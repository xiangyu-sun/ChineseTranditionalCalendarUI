import SwiftUI
import ChineseAstrologyCalendar

/// Header showing the month title, year, and navigation arrows.
public struct MonthHeaderView: View {

    let month: CalendarMonth
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onToday: () -> Void

    @Environment(\.calendarTheme) private var theme
    @Environment(\.calendarLanguage) private var language
    @Environment(\.locale) private var locale

    public init(
        month: CalendarMonth,
        onPrevious: @escaping () -> Void,
        onNext: @escaping () -> Void,
        onToday: @escaping () -> Void
    ) {
        self.month = month
        self.onPrevious = onPrevious
        self.onNext = onNext
        self.onToday = onToday
    }

    public var body: some View {
        HStack {
            Button(language.string("Previous month"), systemImage: "chevron.left", action: onPrevious)
                .labelStyle(.iconOnly)
                .imageScale(.large)

            Spacer()

            VStack(spacing: 2) {
                Text(month.title(in: language, locale: locale))
                    .font(theme.headerFont)

                // Chinese year info for the first day
                if let firstDay = month.days.first {
                    Text(chineseYearText(for: firstDay))
                        .font(.caption)
                        .foregroundStyle(theme.pageStyle == .almanac ? theme.headerTextColor : theme.secondaryTextColor)
                }
            }
            // The almanac's page turn is the transition; two titles fading
            // through each other on the band only blur it.
            .contentTransition(theme.pageStyle == .almanac ? .identity : .interpolate)
            .accessibilityElement(children: .combine)

            Spacer()

            Button(language.string("Go to today"), systemImage: "calendar.circle", action: onToday)
                .labelStyle(.iconOnly)
                .imageScale(.large)

            Button(language.string("Next month"), systemImage: "chevron.right", action: onNext)
                .labelStyle(.iconOnly)
                .imageScale(.large)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .calendarHeaderStyle()
    }

    private func chineseYearText(for date: CalendarDate) -> String {
        var parts: [String] = []
        if let nian = date.yearPillarText(in: language) {
            parts.append(nian)
        }
        let emoji = date.zodiacEmoji
        if !emoji.isEmpty {
            parts.append(emoji)
        }
        return parts.joined(separator: " ")
    }
}

#Preview {
    MonthHeaderView(
        month: CalendarMonth(containing: .now),
        onPrevious: {},
        onNext: {},
        onToday: {}
    )
}
