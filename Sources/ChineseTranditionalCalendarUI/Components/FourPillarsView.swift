import SwiftUI
import ChineseAstrologyCalendar

/// Displays the Four Pillars (四柱 / BaZi) for a given date.
///
/// Shows the pillars in a horizontal row, each displaying the Ganzhi
/// (天干地支) pair. The hour pillar appears only when the date is today, and
/// follows the clock; any other day shows its year, month and day (三柱).
public struct FourPillarsView: View {

    let calendarDate: CalendarDate
    let showsHour: Bool

    @Environment(\.calendarTheme) private var theme
    @Environment(\.calendarLanguage) private var language

    /// - Parameter showsHour: Pass false in a widget that isn't redrawn every
    ///   two hours, or the hour pillar it was drawn with goes stale.
    public init(calendarDate: CalendarDate, showsHour: Bool = true) {
        self.calendarDate = calendarDate
        self.showsHour = showsHour
    }

    public var body: some View {
        TimelineView(.everyMinute) { context in
            pillars(shiZhu: showsHour ? calendarDate.shiZhu(at: context.date) : nil)
        }
    }

    private func pillars(shiZhu: Ganzhi?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(language.string(shiZhu == nil ? "三柱" : "四柱八字"), systemImage: "square.grid.4x3.fill")
                .font(.subheadline)
                .fontWeight(.semibold)

            HStack(spacing: 12) {
                pillarColumn(title: language.string("年柱"), ganzhi: calendarDate.nianZhu)
                pillarColumn(title: language.string("月柱"), ganzhi: calendarDate.yueZhu)
                pillarColumn(title: language.string("日柱"), ganzhi: calendarDate.riZhu)
                if let shiZhu {
                    pillarColumn(title: language.string("時柱"), ganzhi: shiZhu)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Self.accessibilityText(for: calendarDate, shiZhu: shiZhu, in: language))
    }

    @ViewBuilder
    private func pillarColumn(title: String, ganzhi: Ganzhi?) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(theme.secondaryTextColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            if let ganzhi {
                Text(ganzhi.localizedName(in: language))
                    .almanacDisplay(.title3, weight: .medium)
                    .foregroundStyle(theme.primaryTextColor)
                    // Pinyin pairs ("Jiǎchén") outgrow a narrow column.
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            } else {
                Text("--")
                    .font(.title3)
                    .foregroundStyle(theme.secondaryTextColor.opacity(0.5))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(.quaternary.opacity(0.3), in: RoundedRectangle(cornerRadius: 8))
    }

    /// The spoken summary: "四柱: 年甲辰, …" or "Four Pillars: Year Jiǎchén, …",
    /// and "三柱: …" without an hour.
    nonisolated static func accessibilityText(
        for calendarDate: CalendarDate,
        shiZhu: Ganzhi?,
        in language: DisplayLanguage
    ) -> String {
        var pillars = [
            (language.string("年"), calendarDate.nianZhu),
            (language.string("月"), calendarDate.yueZhu),
            (language.string("日"), calendarDate.riZhu)
        ]
        if let shiZhu { pillars.append((language.string("時"), shiZhu)) }
        let space = language.isChinese ? "" : " "
        return (shiZhu == nil ? language.string("三柱") + ": " : language.string("四柱: ")) + pillars.map { "\($0.0)\(space)\($0.1?.localizedName(in: language) ?? "")" }.joined(separator: ", ")
    }
}

#Preview {
    FourPillarsView(calendarDate: CalendarDate(date: .now))
        .padding()
}

#Preview("Traditional theme") {
    FourPillarsView(calendarDate: CalendarDate(date: .now))
        .padding()
        .calendarTheme(.traditional)
}
