import Foundation

/// The wave as numbers ready to draw: every value is scaled to 0...1 of the chart height.
struct WaveChart: Codable, Hashable {
    var values: [Double]
    /// The "just right" range, drawn as a green band.
    var rangeLow: Double
    var rangeHigh: Double
    /// Where "now" is, from 0 (left edge) to 1 (right edge).
    var now: Double
    /// Where each drink was, from 0 to 1. Drinks outside the window are left out.
    var drinks: [Double]
    /// Where each meal was, from 0 to 1.
    var meals: [Double] = []
    var start: Date
    var end: Date

    static let empty = WaveChart(values: [], rangeLow: 0.6, rangeHigh: 0.8, now: 0, drinks: [], start: .now, end: .now)
}

/// When I will be "just right" (inside the range), or when I go overboard (above it).
enum JustRightTiming: Codable, Hashable {
    /// The wave is still rising and gets into the range at this moment.
    case at(Date)
    /// I am in the range right now, and the wave is not heading above it.
    case now
    /// The wave is heading above the range and gets there at this moment.
    case overboardAt(Date)
    /// I am above the range: overboard.
    case overboard
    /// The drinks so far will not get me there.
    case notReached

    var isOverboard: Bool {
        switch self {
        case .overboard, .overboardAt: true
        default: false
        }
    }
}

/// Everything the screens, the Live Activity and the widget show about tonight, at one moment.
struct NightSummary {
    let date: Date
    let kcal: Int
    let denars: Int
    /// Tonight's drinks counted in my default drink (a shot counts as 1.5 beers).
    let count: Double
    let limit: Int
    let unitName: String
    let level: Double
    let peakAhead: Double
    let range: JustRightRange
    let color: WaveColor
    /// When I can have my next default drink. Equal to `date` means now; `nil` means not tonight.
    let nextDrinkAt: Date?
    /// When I will be "just right" with what I already had.
    let justRightTiming: JustRightTiming

    private let doses: [WaveModel.Dose]
    private let meals: [WaveModel.Meal]
    private let drinkTimes: [Date]
    private let model: WaveModel

    init(state: AppState, at date: Date, model: WaveModel? = nil) {
        let settings = state.settings
        let model = model ?? WaveModel(body: settings.body)
        let defaultDrink = settings.defaultDrink
        let drinks = state.drinks.filter { $0.time <= date }

        self.date = date
        self.model = model
        kcal = drinks.reduce(0) { $0 + $1.kcal }
        denars = drinks.reduce(0) { $0 + $1.priceDenars }
        count = drinks.reduce(0.0) { total, drink in
            total + Double(defaultDrink.limitPerNight) / max(drink.limitPerNight, 0.1) * drink.portion
        }
        limit = defaultDrink.limitPerNight
        unitName = Self.plural(defaultDrink.name)

        doses = drinks.map { WaveModel.Dose(time: $0.time, grams: $0.grams) }
        meals = state.meals.filter { $0.time <= date }.map { WaveModel.Meal(time: $0.time, size: $0.size) }
        drinkTimes = drinks.map(\.time)
        // "Just right" has its own drink type, so the default drink does not change it.
        let middle = model.justRightLevel(
            count: settings.justRightCount,
            grams: settings.justRightDrink.gramsOfAlcohol,
            hours: settings.justRightHours,
            meal: settings.justRightMeal
        )
        range = JustRightRange(middle: middle, percent: settings.justRightRangePercent)
        level = model.level(doses, meals: meals, at: date)
        peakAhead = model.peak(doses, meals: meals, after: date)
        color = model.color(level: level, peakAhead: peakAhead, range: range)
        nextDrinkAt = model.nextDrinkTime(doses, meals: meals, now: date, grams: defaultDrink.gramsOfAlcohol, range: range)

        // The same edges as the colour and the green band on the chart.
        if level > range.overboardLine {
            justRightTiming = .overboard
        } else if peakAhead > range.overboardLine,
                  let over = model.firstTime(doses, meals: meals, reaching: range.overboardLine * 1.0001, after: date) {
            // Heading above the range: that matters more than when I pass through it.
            justRightTiming = .overboardAt(over)
        } else if level >= range.low {
            justRightTiming = .now
        } else if peakAhead >= range.low,
                  let reach = model.firstTime(doses, meals: meals, reaching: range.low, after: date) {
            justRightTiming = .at(reach)
        } else {
            justRightTiming = .notReached
        }
    }

    /// Minutes until I am "just right" (or overboard), rounded up. `nil` unless a countdown runs.
    var minutesToJustRight: Int? {
        guard let reach = justRightDate else { return nil }
        return max(1, Int((reach.timeIntervalSince(date) / 60).rounded(.up)))
    }

    /// The moment of the countdown: getting "just right", or going overboard.
    var justRightDate: Date? {
        switch justRightTiming {
        case .at(let reach), .overboardAt(let reach): reach
        default: nil
        }
    }

    /// Big value for the screens: "20 min", "Now", "OVERBOARD", "Not yet".
    var justRightValue: String {
        switch justRightTiming {
        case .at, .overboardAt: Format.minutes(minutesToJustRight ?? 1)
        case .now: "Now"
        case .overboard: "OVERBOARD"
        case .notReached: "Not yet"
        }
    }

    /// Small label above the big value.
    var justRightLabel: String {
        switch justRightTiming {
        case .at: "Just right in"
        case .now, .notReached: "Just right"
        case .overboardAt: "Overboard in"
        case .overboard: "You are"
        }
    }

    /// "Just right in 25 min", "You're just right now", ...
    var justRightText: String {
        switch justRightTiming {
        case .at: "Just right in \(Format.minutes(minutesToJustRight ?? 1))"
        case .now: "You're just right now"
        case .overboardAt: "Overboard in \(Format.minutes(minutesToJustRight ?? 1))"
        case .overboard: "OVERBOARD"
        case .notReached: "Not there with what you've had"
        }
    }

    var canDrinkNow: Bool {
        guard let next = nextDrinkAt else { return false }
        return next <= date
    }

    /// Minutes until the next drink, rounded up. 0 means now.
    var minutesToNextDrink: Int? {
        guard let next = nextDrinkAt else { return nil }
        return max(0, Int((next.timeIntervalSince(date) / 60).rounded(.up)))
    }

    func chart(from start: Date, to end: Date, points: Int) -> WaveChart {
        let values = model.samples(doses, meals: meals, from: start, to: end, count: points)
        let top = max(range.high * 1.25, (values.max() ?? 0) * 1.1, 0.05)
        let span = end.timeIntervalSince(start)
        func position(_ t: Date) -> Double { span > 0 ? t.timeIntervalSince(start) / span : 0 }
        return WaveChart(
            values: values.map { min($0 / top, 1) },
            rangeLow: range.low / top,
            rangeHigh: range.high / top,
            now: min(max(position(date), 0), 1),
            drinks: drinkTimes.map(position).filter { (0...1).contains($0) },
            meals: meals.map { position($0.time) }.filter { (0...1).contains($0) },
            start: start,
            end: end
        )
    }

    /// The small wave on the lock screen: one hour back, two hours ahead.
    func lockScreenChart() -> WaveChart {
        chart(from: date.addingTimeInterval(-3600), to: date.addingTimeInterval(2 * 3600), points: 37)
    }

    static func plural(_ name: String) -> String {
        let lower = name.lowercased()
        return lower.hasSuffix("s") ? lower : lower + "s"
    }
}

enum Format {
    /// 3 -> "3", 5.5 -> "5.5", 4.33 -> "4.3"
    static func count(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        if rounded == rounded.rounded() {
            return String(Int(rounded))
        }
        return String(format: "%.1f", rounded)
    }

    /// Sizes and percentages: 0.15 -> "0.15", 0.5 -> "0.5", 5 -> "5"
    static func amount(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)))
    }

    static func minutes(_ minutes: Int) -> String {
        if minutes < 60 { return "\(minutes) min" }
        let h = minutes / 60
        let m = minutes % 60
        return m == 0 ? "\(h) h" : "\(h) h \(m) min"
    }

    static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    static func clock(minutesAfterMidnight: Int) -> String {
        String(format: "%02d:%02d", minutesAfterMidnight / 60, minutesAfterMidnight % 60)
    }
}
