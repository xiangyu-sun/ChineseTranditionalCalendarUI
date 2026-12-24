import SwiftUI

// MARK: - CalendarPageBackground

/// The page behind the calendar, in the current theme: `backgroundColor`, with
/// a paper texture in the almanac style.
///
/// The package's views draw it themselves. Put it behind the rest of the screen
/// too, so that the calendar doesn't sit on a page of another colour.
public struct CalendarPageBackground: View {
    @Environment(\.calendarTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    public init() {}

    public var body: some View {
        if theme.pageStyle == .almanac {
            let paper = Rectangle().fill(theme.backgroundColor)
            #if os(watchOS)
            paper
            #else
            paper.colorEffect(
                ShaderLibrary.bundle(.module).almanacPaper(.float(colorScheme == .dark ? 0.6 : 1)))
            #endif
        } else {
            theme.backgroundColor
        }
    }
}

// MARK: - Header band

/// A band whose lower edge is punched, like the binding of a tear-off pad.
struct PerforatedBand: Shape {
    var notch: CGFloat = 2.5
    var pitch: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        let count = max(1, Int(rect.width / pitch))
        let step = rect.width / CGFloat(count)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        for index in (0..<count).reversed() {
            let centre = CGPoint(x: rect.minX + (CGFloat(index) + 0.5) * step, y: rect.maxY)
            path.addLine(to: CGPoint(x: centre.x + notch, y: rect.maxY))
            path.addArc(
                center: centre, radius: notch,
                startAngle: .degrees(0), endAngle: .degrees(180), clockwise: true)
        }
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct CalendarHeaderStyle: ViewModifier {
    @Environment(\.calendarTheme) private var theme

    func body(content: Content) -> some View {
        if theme.pageStyle == .almanac {
            content
                .foregroundStyle(theme.headerTextColor)
                .tint(theme.headerTextColor)
                .fontDesign(.serif)
                .padding(.bottom, 4)
                .background(theme.headerBackgroundColor, in: PerforatedBand())
        } else {
            content
        }
    }
}

// MARK: - Frame

/// The thick and thin rules printed around an almanac page.
struct AlmanacFrame: View {
    var outer: CGFloat = 2.5
    var gap: CGFloat = 2.5
    @Environment(\.calendarTheme) private var theme

    var body: some View {
        Rectangle()
            .strokeBorder(theme.headerBackgroundColor, lineWidth: outer)
            .overlay {
                Rectangle()
                    .strokeBorder(theme.headerBackgroundColor, lineWidth: 0.75)
                    .padding(outer + gap)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// Room to leave so that content starts inside the inner rule.
    var inset: CGFloat { outer + gap + 0.75 }
}

private struct AlmanacFramed: ViewModifier {
    let margin: CGFloat
    @Environment(\.calendarTheme) private var theme

    func body(content: Content) -> some View {
        if theme.pageStyle == .almanac {
            let frame = AlmanacFrame()
            content
                // A page being torn off stays inside its frame.
                .clipped()
                .padding(frame.inset)
                .overlay { frame }
                .padding(.horizontal, margin)
        } else {
            content
        }
    }
}

// MARK: - Day marks

/// What marks a selected day or today in the almanac style: a solid seal, or a
/// carved double outline.
struct AlmanacDayMark: View {
    let isSelected: Bool
    let isToday: Bool
    let seed: Int
    @Environment(\.calendarTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if isSelected {
                seal
                    // Comes down onto the page like a stamp.
                    .transition(reduceMotion ? .opacity : .scale(scale: 1.25).combined(with: .opacity))
            } else if isToday {
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(theme.accentColor, lineWidth: 1.5)
                    .overlay {
                        RoundedRectangle(cornerRadius: 1.5)
                            .strokeBorder(theme.accentColor, lineWidth: 0.5)
                            .padding(3)
                    }
            }
        }
        .padding(1)
        .animation(.easeOut(duration: 0.16), value: isSelected)
    }

    @ViewBuilder
    private var seal: some View {
        #if os(watchOS)
        RoundedRectangle(cornerRadius: 4).fill(theme.selectionColor)
        #else
        GeometryReader { geometry in
            Rectangle()
                .fill(theme.selectionColor)
                .colorEffect(
                    ShaderLibrary.bundle(.module).almanacSeal(.float2(geometry.size), .float(Float(seed))))
        }
        #endif
    }
}

// MARK: - Page turn

/// Tears the page off (`progress` 0 to 1).
private struct AlmanacTear: ViewModifier, @preconcurrency Animatable {
    var progress: Double
    let paper: Color

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        #if os(watchOS)
        content.opacity(1 - progress)
        #else
        // One flat page first: without it the effect runs on every cell apart.
        content.compositingGroup().visualEffect { [progress, paper] view, proxy in
            view.layerEffect(
                ShaderLibrary.bundle(.module).almanacTear(
                    .float2(proxy.size), .float(progress), .color(paper)),
                maxSampleOffset: proxy.size)
        }
        #endif
    }
}

/// Shows `page`, and tears the old one off when it changes. Going back lays the
/// earlier page down again. With Reduce Motion the pages cross-fade.
struct AlmanacPageTurner<Page: Equatable, Content: View>: View {
    let page: Page
    let isForward: (_ old: Page, _ new: Page) -> Bool
    @ViewBuilder let content: (Page) -> Content

    @State private var turn: Turn?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Turn {
        let id = UUID()
        let moving: Page
        let resting: Page
        let isForward: Bool
    }

    var body: some View {
        ZStack(alignment: .top) {
            content(turn?.resting ?? page)
                // Only the page on top moves; this one is simply there.
                .animation(nil, value: page)
            if let turn {
                MovingPage(isForward: turn.isForward, fades: reduceMotion) {
                    content(turn.moving)
                } onEnd: {
                    if self.turn?.id == turn.id { self.turn = nil }
                }
                .id(turn.id)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .onChange(of: page) { old, new in
            let forward = isForward(old, new)
            turn = Turn(moving: forward ? old : new, resting: forward ? new : old, isForward: forward)
        }
    }

    private struct MovingPage<Sheet: View>: View {
        let isForward: Bool
        let fades: Bool
        @ViewBuilder let sheet: Sheet
        let onEnd: () -> Void

        @State private var progress: Double
        @Environment(\.calendarTheme) private var theme

        init(isForward: Bool, fades: Bool, @ViewBuilder sheet: () -> Sheet, onEnd: @escaping () -> Void) {
            self.isForward = isForward
            self.fades = fades
            self.sheet = sheet()
            self.onEnd = onEnd
            _progress = State(initialValue: isForward ? 0 : 1)
        }

        var body: some View {
            let page = sheet.background { CalendarPageBackground() }
            Group {
                if fades {
                    page.opacity(1 - progress)
                } else {
                    page.modifier(AlmanacTear(progress: progress, paper: theme.backgroundColor))
                }
            }
            .onAppear {
                // A page leaves quickly, and settles gently when it is laid back.
                let tear = isForward
                    ? Animation.timingCurve(0.35, 0, 0.6, 0.9, duration: 0.55)
                    : .timingCurve(0.3, 0.1, 0.2, 1, duration: 0.6)
                withAnimation(fades ? .linear(duration: 0.2) : tear) {
                    progress = isForward ? 1 : 0
                } completion: {
                    onEnd()
                }
            }
        }
    }
}

// MARK: - Brush ink

/// Draws display text as brush ink on the almanac's paper: uneven edges, and dry
/// streaks (飛白) along the strokes. Nothing in the plain style.
private struct AlmanacInk: ViewModifier {
    /// The text's size in points. The marks scale with it, and with Dynamic Type.
    @ScaledMetric private var fontSize: CGFloat
    @Environment(\.calendarTheme) private var theme
    @Environment(\.colorSchemeContrast) private var contrast

    init(fontSize: CGFloat, relativeTo textStyle: Font.TextStyle) {
        _fontSize = ScaledMetric(wrappedValue: fontSize, relativeTo: textStyle)
    }

    func body(content: Content) -> some View {
        #if os(watchOS)
        content
        #else
        // Streaks cost contrast, so they go when more of it is asked for.
        if theme.pageStyle == .almanac, contrast == .standard {
            // Capped: on the day numeral, marks that kept growing look like damage.
            let grain = min(max(fontSize * 0.045, 0.5), 2)
            // Streaks as fine as the strokes hurt legibility, so small text stays wetter.
            let dryness = min(max((fontSize - 14) / 40, 0.15), 1)
            content.layerEffect(
                ShaderLibrary.bundle(.module).almanacBrushInk(
                    .float(grain), .float(dryness), .float(1)),
                maxSampleOffset: CGSize(width: grain * 6, height: grain * 6))
        } else {
            content
        }
        #endif
    }
}

/// The font of a display line and, in the almanac style, its ink. See
/// `almanacDisplay(_:weight:)`.
private struct AlmanacDisplay: ViewModifier {
    let textStyle: Font.TextStyle
    let weight: Font.Weight
    let design: Font.Design?
    @Environment(\.calendarTheme) private var theme
    @Environment(\.calendarLanguage) private var language

    func body(content: Content) -> some View {
        #if os(watchOS)
        content.font(systemFont)
        #else
        if theme.pageStyle == .almanac {
            content
                .font(calligraphy ?? systemFont)
                .almanacInk(fontSize: defaultSize, relativeTo: textStyle)
                .task(id: language) { AlmanacCalligraphy.shared.request(for: language) }
        } else {
            content.font(systemFont)
        }
        #endif
    }

    private var systemFont: Font {
        .system(textStyle, design: design).weight(weight)
    }

    #if !os(watchOS)
    /// Weibei looks small for its point size, so it is set a little larger.
    private var calligraphy: Font? {
        AlmanacCalligraphy.shared.fontName(for: language).map {
            .custom($0, size: defaultSize * 1.2, relativeTo: textStyle)
        }
    }

    /// The text style's size at the default Dynamic Type setting.
    private var defaultSize: CGFloat {
        #if os(macOS)
        textStyle == .title2 ? 17 : 15
        #else
        textStyle == .title2 ? 22 : 20
        #endif
    }
    #endif
}

// MARK: - View helpers

extension View {
    /// Sets a month or year header on the almanac's red band; nothing otherwise.
    func calendarHeaderStyle() -> some View {
        modifier(CalendarHeaderStyle())
    }

    /// Prints the almanac's double rule around the page; nothing otherwise.
    func almanacFramed(margin: CGFloat = 0) -> some View {
        modifier(AlmanacFramed(margin: margin))
    }

    /// Prints display text in brush ink in the almanac style; nothing otherwise.
    /// `fontSize` is the font's size at the default Dynamic Type setting. Leave
    /// captions and running text alone: streaks make them hard to read.
    func almanacInk(fontSize: CGFloat, relativeTo textStyle: Font.TextStyle) -> some View {
        modifier(AlmanacInk(fontSize: fontSize, relativeTo: textStyle))
    }

    /// Sets the font of a short display line (`.title2` or `.title3`). The almanac
    /// style draws it in brush ink, and Chinese in Weibei once that is available.
    func almanacDisplay(
        _ textStyle: Font.TextStyle, weight: Font.Weight, design: Font.Design? = nil
    ) -> some View {
        modifier(AlmanacDisplay(textStyle: textStyle, weight: weight, design: design))
    }
}
