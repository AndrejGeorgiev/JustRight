import Foundation

enum Sex: String, Codable, CaseIterable, Identifiable, Hashable {
    case male, female

    var id: String { rawValue }
    var title: String { self == .male ? "Male" : "Female" }
}

/// The body the wave is calculated for. Set in Settings › Me. Only used for the estimate.
struct Body: Codable, Hashable {
    var weightKg: Double
    var heightCm: Double
    var sex: Sex = .male

    static let me = Body(weightKg: 68, heightCm: 174, sex: .male)

    /// How much of the body the alcohol spreads into (Seidl formula).
    /// Women have less body water, so the same drink raises the level more.
    /// For a man of 68 kg and 174 cm this is about 0.79.
    var distributionFactor: Double {
        let factor: Double
        switch sex {
        case .male: factor = 0.31608 - 0.004821 * weightKg + 0.004632 * heightCm
        case .female: factor = 0.31223 - 0.006446 * weightKg + 0.004466 * heightCm
        }
        return min(max(factor, 0.4), 0.95)
    }

    /// Grams of alcohol that raise the level by 1 ‰.
    var gramsPerPromille: Double {
        distributionFactor * weightKg
    }
}

/// Where the wave is heading, compared with the "just right" range.
enum WaveColor: String, Codable, Hashable, CaseIterable {
    /// Below the range, and the drinks so far won't get me into it: warming up.
    case blue
    /// In the range, or on the way into it: just right.
    case green
    /// Heading above the range: slow down.
    case yellow
    /// Above the range: overboard.
    case red
}

/// The "just right" range: from `low` to `high` (promille).
struct JustRightRange: Hashable {
    var low: Double
    var high: Double
    /// The top of my perfect night's wave, the middle of the range.
    var middle: Double

    init(middle: Double, percent: Int) {
        let share = Double(max(percent, 0)) / 100
        self.middle = middle
        low = middle * (1 - share)
        high = middle * (1 + share)
    }

    /// A hair of tolerance, so rounding does not flip "just right" to "overboard".
    var overboardLine: Double { high * 1.0005 }
}

/// How much a meal changes the wave. Rough estimates, not exact science.
extension MealSize {
    /// How much slower alcohol goes into the blood right after eating (0.6 = 60% slower).
    var slowdown: Double {
        switch self {
        case .snack: 0.4
        case .normal: 0.6
        case .big: 0.7
        }
    }

    /// Share of the alcohol that never reaches the blood when drunk right after eating.
    var loss: Double {
        switch self {
        case .snack: 0.05
        case .normal: 0.15
        case .big: 0.2
        }
    }

    /// How long the meal has an effect. It fades evenly to nothing over this time.
    var duration: TimeInterval {
        switch self {
        case .snack: 1.5 * 3600
        case .normal: 3 * 3600
        case .big: 4 * 3600
        }
    }
}

/// Estimates the alcohol level (in promille) over time.
///
/// It is a rough model, not exact science:
/// - Each drink lands in the stomach and is absorbed gradually (most of it within about an hour).
/// - Food in the stomach slows that down, and a little of the alcohol never reaches the blood.
/// - The body removes a fixed amount per hour.
///
/// The absolute numbers do not matter much: the app only compares the wave against the
/// wave of my "just right" night, computed with the same model.
struct WaveModel {
    var body: Body = .me
    /// Share of what is in the stomach that gets absorbed per hour (first-order), on an empty stomach.
    var absorptionPerHour: Double = 3.0
    /// Promille removed per hour.
    var eliminationPerHour: Double = 0.15
    /// Simulation step.
    var stepSeconds: TimeInterval = 60

    /// In the "just right" night, the meal is eaten this long before the first drink.
    static let referenceMealLead: TimeInterval = 3600

    struct Dose: Hashable {
        var time: Date
        var grams: Double
    }

    struct Meal: Hashable {
        var time: Date
        var size: MealSize
    }

    /// The strongest food effect at a moment, from all meals eaten before it.
    func foodEffect(_ meals: [Meal], at t: Date) -> (slowdown: Double, loss: Double) {
        var slowdown = 0.0
        var loss = 0.0
        for meal in meals where meal.time <= t {
            let elapsed = t.timeIntervalSince(meal.time)
            guard elapsed < meal.size.duration else { continue }
            let strength = 1 - elapsed / meal.size.duration
            slowdown = max(slowdown, meal.size.slowdown * strength)
            loss = max(loss, meal.size.loss * strength)
        }
        return (slowdown, loss)
    }

    /// Runs the simulation from the first dose (or `from`) until `until`,
    /// calling `visit` for every step at or after `from`.
    func simulate(_ doses: [Dose], meals: [Meal] = [], from: Date, until: Date, visit: (Date, Double) -> Void) {
        let sorted = doses.sorted { $0.time < $1.time }
        var t = min(from, sorted.first?.time ?? from)
        var stomach = 0.0
        var level = 0.0
        var next = 0
        let dtHours = stepSeconds / 3600
        let emptyStomachShare = 1 - exp(-absorptionPerHour * dtHours)

        while t <= until {
            let food = meals.isEmpty ? (slowdown: 0.0, loss: 0.0) : foodEffect(meals, at: t)
            while next < sorted.count, sorted[next].time <= t {
                stomach += sorted[next].grams * (1 - food.loss)
                next += 1
            }
            if t >= from {
                visit(t, level)
            }
            let share = food.slowdown == 0
                ? emptyStomachShare
                : 1 - exp(-absorptionPerHour * (1 - food.slowdown) * dtHours)
            let absorbed = stomach * share
            stomach -= absorbed
            level += absorbed / body.gramsPerPromille
            level = max(0, level - eliminationPerHour * dtHours)
            t = t.addingTimeInterval(stepSeconds)
        }
    }

    /// The level right now.
    func level(_ doses: [Dose], meals: [Meal] = [], at date: Date) -> Double {
        var result = 0.0
        simulate(doses, meals: meals, from: date, until: date) { _, level in result = level }
        return result
    }

    /// The highest point of the wave from `date` on, assuming no more drinks.
    func peak(_ doses: [Dose], meals: [Meal] = [], after date: Date) -> Double {
        let lastDose = doses.map(\.time).max() ?? date
        // With food, absorption is slower, so the top of the wave can come later.
        let horizon = max(lastDose, date).addingTimeInterval(meals.isEmpty ? 5 * 3600 : 7 * 3600)
        var highest = 0.0
        simulate(doses, meals: meals, from: date, until: horizon) { _, level in highest = max(highest, level) }
        return highest
    }

    /// The first moment from `date` on when the wave reaches `threshold`, assuming no more drinks.
    /// `nil` if it never gets there.
    func firstTime(_ doses: [Dose], meals: [Meal] = [], reaching threshold: Double, after date: Date) -> Date? {
        let lastDose = doses.map(\.time).max() ?? date
        let horizon = max(lastDose, date).addingTimeInterval(meals.isEmpty ? 5 * 3600 : 7 * 3600)
        var found: Date?
        simulate(doses, meals: meals, from: date, until: horizon) { t, level in
            if found == nil, level >= threshold { found = t }
        }
        return found
    }

    /// Levels at `count` evenly spaced points between `from` and `to`.
    func samples(_ doses: [Dose], meals: [Meal] = [], from: Date, to: Date, count: Int) -> [Double] {
        guard count > 1, to > from else { return [level(doses, meals: meals, at: from)] }
        let spacing = to.timeIntervalSince(from) / Double(count - 1)
        var all: [(Date, Double)] = []
        simulate(doses, meals: meals, from: from, until: to.addingTimeInterval(stepSeconds)) { t, level in all.append((t, level)) }
        var result: [Double] = []
        var index = 0
        for i in 0..<count {
            let target = from.addingTimeInterval(Double(i) * spacing)
            while index + 1 < all.count, all[index + 1].0 <= target {
                index += 1
            }
            result.append(all.isEmpty ? 0 : all[index].1)
        }
        return result
    }

    /// The "just right" level: the top of the wave after `count` drinks of `grams` each,
    /// spread evenly over `hours` (first one at the start, last one at the end),
    /// optionally after a meal eaten an hour before the first drink.
    func justRightLevel(count: Int, grams: Double, hours: Double, meal: MealSize? = nil) -> Double {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let doses: [Dose] = (0..<max(count, 1)).map { i in
            let offset = count > 1 ? hours * 3600 * Double(i) / Double(count - 1) : 0
            return Dose(time: start.addingTimeInterval(offset), grams: grams)
        }
        let meals = meal.map { [Meal(time: start.addingTimeInterval(-Self.referenceMealLead), size: $0)] } ?? []
        return peak(doses, meals: meals, after: start)
    }

    /// The colour: where I am now and where the wave is heading, compared with the range.
    func color(level: Double, peakAhead: Double, range: JustRightRange) -> WaveColor {
        if level > range.overboardLine { return .red }
        if peakAhead > range.overboardLine { return .yellow }
        if peakAhead >= range.low { return .green }
        return .blue
    }

    /// The earliest moment from `now` when one more drink of `grams` would not push
    /// the wave above the "just right" range. `nil` if that does not happen within 12 hours.
    func nextDrinkTime(_ doses: [Dose], meals: [Meal] = [], now: Date, grams: Double, range: JustRightRange) -> Date? {
        let limit = range.overboardLine
        func fine(_ t: Date) -> Bool {
            peak(doses + [Dose(time: t, grams: grams)], meals: meals, after: t) <= limit
        }
        if fine(now) { return now }
        let coarse: TimeInterval = 5 * 60
        var previous = now
        var t = now.addingTimeInterval(coarse)
        let end = now.addingTimeInterval(12 * 3600)
        while t <= end {
            if fine(t) {
                // Refine minute by minute inside the last 5 minutes.
                var m = previous.addingTimeInterval(60)
                while m < t {
                    if fine(m) { return m }
                    m = m.addingTimeInterval(60)
                }
                return t
            }
            previous = t
            t = t.addingTimeInterval(coarse)
        }
        return nil
    }
}
