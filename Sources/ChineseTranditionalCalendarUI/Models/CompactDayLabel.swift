import Foundation
import ChineseAstrologyCalendar

// MARK: - Short labels for tight cells

/// Spanish day-cell text. A cell gives its label one line of roughly 35–50 pt,
/// where "Comienzo de la primavera" or "Calor menor"/"Calor mayor" would be cut
/// to the same few letters. Detail screens and VoiceOver keep the full names.
enum SpanishCellLabel {

    /// The most characters a short label may have.
    static let maximumLength = 10

    static func solarTerm(_ jieqi: Jieqi) -> String {
        switch jieqi {
        case .startOfSpring: "Primavera"
        case .rainWater: "Lluvias"
        case .awakeningOfInsects: "Insectos"
        case .springEquinox: "Eq. prim."
        case .clearAndBright: "Qingming"
        case .grainRain: "Ll. grano"
        case .startOfSummer: "Verano"
        case .grainBuds: "Plenitud"
        case .grainInEar: "Espigas"
        case .summerSolstice: "Sol. ver."
        // The size comes first: it is what tells each pair apart.
        case .minorHeat: "Peq. calor"
        case .majorHeat: "Gran calor"
        case .startOfAutumn: "Otoño"
        case .endOfHeat: "Fin calor"
        case .whiteDew: "R. blanco"
        case .autumnEquinox: "Eq. otoño"
        case .coldDew: "Rocío frío"
        case .frostDescent: "Escarcha"
        case .startOfWinter: "Invierno"
        case .minorSnow: "Peq. nieve"
        case .majorSnow: "Gran nieve"
        case .winterSolstice: "Sol. inv."
        case .minorCold: "Peq. frío"
        case .majorCold: "Gran frío"
        }
    }

    static func festival(_ festival: ChineseFestival) -> String {
        switch festival {
        case .springFestival: "Año Nuevo"
        case .lanternFestival: "Faroles"
        case .dragonRaisesHead: "Dragón"
        case .qingming: "Qingming"
        case .dragonBoat: "Bote drag."
        case .doubleSeventhNight: "Qixi"
        case .ghostFestival: "Fantasmas"
        case .midAutumn: "M. otoño"
        case .doubleNinth: "Doble 9"
        // The same day as the solar term, so the same label.
        case .dongzhi: "Sol. inv."
        case .laba: "Laba"
        case .littleNewYear: "Peq. año"
        }
    }

    /// A leap month, e.g. "6.º bis" for "6.º mes intercalar". Ordinary months
    /// ("6.º mes") already fit.
    static func leapMonth(_ number: Int) -> String {
        "\(number).º bis"
    }

    /// Short labels keyed by the full Spanish name, which is all a
    /// ``SpecialDay`` from an injected source carries.
    static let byFullName: [String: String] = {
        var labels: [String: String] = [:]
        for jieqi in Jieqi.allCases {
            labels[jieqi.localizedName(in: .es)] = solarTerm(jieqi)
        }
        for item in ChineseFestival.allCases {
            labels[item.localizedName(in: .es)] = festival(item)
        }
        for month in (1...12).compactMap({ LunarMonth(number: $0, isLeap: true) }) {
            labels[month.localizedName(in: .es)] = leapMonth(month.number)
        }
        return labels
    }()
}

extension DayLabel {

    /// The text a day cell draws: ``text``, shortened in Spanish. Names with no
    /// short form, such as user-defined days, are returned unchanged.
    func cellText(in language: DisplayLanguage) -> String {
        guard language == .es else { return text }
        return SpanishCellLabel.byFullName[text] ?? text
    }

    /// How far the label may reach into each side of the cell's `padding`.
    /// Spanish named days keep 1 pt, which adds about 6 pt of text width. Lunar
    /// day labels are short and keep the padding, so neighbours don't crowd.
    func cellOutset(in language: DisplayLanguage, padding: CGFloat) -> CGFloat {
        if case .lunar = self { return 0 }
        return language == .es ? max(0, padding - 1) : 0
    }
}

extension DisplayLanguage {

    /// How far a day-cell label may shrink before it is cut, given the
    /// `standard` factor of the view. Spanish labels run longer than Chinese
    /// ones, so they may shrink further.
    func cellScaleFactor(_ standard: CGFloat) -> CGFloat {
        self == .es ? min(standard, 0.35) : standard
    }
}
