# CLAUDE.md

SwiftUI views for the Chinese calendar. All calendar calculations come from `ChineseAstrologyCalendar`; fix wrong dates or names there,
not here. TianganDizhi and LunarCalendar use this package. iOS 17+, macOS 14+, watchOS 10+, visionOS 1+.

## Commands
```bash
swift build
swift test                                                # skips the snapshot tests
swift test --filter "CalendarDateTests/gregorianComponents"
xcodebuild test -scheme ChineseTranditionalCalendarUI -destination 'platform=iOS Simulator,id=<udid>'   # with snapshots
```

## Conventions
- State uses `@Observable`, unlike the TianganDizhi app, which stays on `ObservableObject`.
- Options go through `CalendarConfiguration` and colours through `.calendarTheme(_:)`, because the apps style and trim the views that way.
- `MonthlyCalendarView` and `WeekStripView` share one `MonthlyCalendarViewModel`, so a change to it affects both.
- `CalendarTheme.pageStyle` switches the drawing (`.plain` or `.almanac`); `.plain` must stay pixel-identical. Almanac inks live in
  `Almanac/AlmanacPalette.swift`, and a test holds every text pair to WCAG AA.
- Display lines use `almanacDisplay(_:weight:)`: brush ink, and Weibei SC/TC in Chinese. Never bundle Weibei (Apple's licence, TN3214); the
  system downloads it at run time, in apps only. Captions and prose stay plain. Snapshots draw neither the ink nor Weibei, so look at the app.
- The ink is `InkEffects`' `.inscription(.brush, fontSize:)`, shared with TianganDizhi: change it there. `Almanac.metal` holds only the
  paper, the seal and the page tear.
- Only today has an hour: `CalendarDate.shiZhu` and `shichen` are nil on any other day. A widget that isn't redrawn every two hours passes
  `FourPillarsView(calendarDate:showsHour: false)`.
- Put `.compositingGroup()` before a `layerEffect` on a grid, or the shader runs on every cell apart.
- A `[[ stitchable ]]` function can't call another one: it builds, then draws nothing at run time ("unresolved visible function reference"). Share code through a `static` helper.
- Snapshot tests need names that are unique in the file: suites share one image per function name.
- Tests use Swift Testing, not XCTest.
- Snapshot tests run on an iOS simulator only. A missing baseline is recorded on the first run, so that run proves nothing: look at the
  new image, commit it from `__Snapshots__/`, and run again. Use fixed dates, never `.now`.

## Localization

Views read `\.calendarLanguage` (`DisplayLanguage`, default `.zhHant`). UI strings are in `Resources/Localizable.xcstrings` (zh-Hant, zh-Hans, en, es; `ru` falls back to English) and are read through `DisplayLanguage.string(_:)` in `Localization/CalendarLanguage.swift`. A new key needs all four values; `StringTableTests` enforces it.

- Library names come from `localizedName(in:)`. Traditional-only almanac prose goes through `prose(_:)`.
- Only Spanish forces a date locale (`dateLocale(preferring:)`); other languages follow the view's `\.locale`.
- Spanish runs long: keep labels short, and give columns that hold names `lineLimit` + `minimumScaleFactor` or room to wrap.
- Day cells draw `DayLabel.cellText(in:)`, not `text`: Spanish short forms live in `Models/CompactDayLabel.swift`
  (at most 10 characters, unique, width-tested). Cells stay one line so the app's large widget keeps its height.
