import Foundation

/// A kind of drink I configure once in settings (beer, wine, shot...).
struct DrinkType: Codable, Identifiable, Hashable {
    var id: UUID
    var name: String
    var sizeLiters: Double
    var abvPercent: Double
    var kcal: Int
    var priceDenars: Int
    /// My reference number for one night, e.g. 6 beers. Also used to convert drinks into each other.
    var limitPerNight: Int
    /// An emoji for the drink. `nil` = guessed from the name.
    var icon: String?

    /// Grams of pure alcohol in one drink. Ethanol weighs 0.789 g per ml.
    var gramsOfAlcohol: Double {
        sizeLiters * 1000 * (abvPercent / 100) * 0.789
    }

    var displayIcon: String {
        if let icon, !icon.trimmingCharacters(in: .whitespaces).isEmpty { return icon }
        return Self.guessIcon(name)
    }

    /// A pixel-art icon (from the app's CocktailIcons folder) that fits the name.
    static func guessIcon(_ name: String) -> String {
        let n = name.lowercased()
        if n.contains("dark") && (n.contains("beer") || n.contains("pivo")) { return "img:drink-dark-beer" }
        if n.contains("ipa") || n.contains("craft") { return "img:drink-ipa" }
        if n.contains("radler") { return "img:drink-radler" }
        if n.contains("cider") { return "img:drink-cider" }
        if n.contains("beer") || n.contains("pivo") || n.contains("lager") { return "img:drink-beer" }
        if n.contains("white wine") { return "img:drink-white-wine" }
        if n.contains("rosé") || n.contains("rose") { return "img:drink-rose" }
        if n.contains("wine") || n.contains("vino") { return "img:drink-red-wine" }
        if n.contains("champagne") { return "img:drink-champagne" }
        if n.contains("prosecco") || n.contains("sparkling") { return "img:drink-prosecco" }
        if n.contains("tequila") { return "img:drink-tequila" }
        if n.contains("jäger") || n.contains("jager") { return "img:drink-jager" }
        if n.contains("whisk") { return "img:drink-whisky" }
        if n.contains("rakija") || n.contains("vodka") || n.contains("mastika") || n.contains("gin") {
            return "img:drink-shot-clear"
        }
        if n.contains("shot") || n.contains("rum") { return "img:drink-shot" }
        return "img:cocktail-gin-tonic"
    }
}

/// One drink I had tonight. Values are copied from the drink type at the moment I add it,
/// so editing a drink type later does not change what I already drank.
struct LoggedDrink: Codable, Identifiable, Hashable {
    var id: UUID
    var typeID: UUID
    var name: String
    var grams: Double
    var kcal: Int
    var priceDenars: Int
    /// The type's reference number, used to convert it into my default drink.
    /// Drinks from the catalog get one from their alcohol, so it can be a fraction.
    var limitPerNight: Double
    var time: Date
    /// How much of the type's normal size this was: 0.66 for a 0.33 L beer when beer is 0.5 L.
    var portion: Double
    var icon: String?

    /// One drink of `type`, in its normal size, or in `sizeLiters` (a custom size).
    /// Alcohol, calories and price scale with the size.
    init(type: DrinkType, sizeLiters: Double? = nil, limitPerNight: Double? = nil, time: Date) {
        let size = sizeLiters ?? type.sizeLiters
        let portion = type.sizeLiters > 0 ? size / type.sizeLiters : 1
        id = UUID()
        typeID = type.id
        name = abs(portion - 1) < 0.001 ? type.name : "\(type.name) \(Format.amount(size)) L"
        grams = type.gramsOfAlcohol * portion
        kcal = Int((Double(type.kcal) * portion).rounded())
        priceDenars = Int((Double(type.priceDenars) * portion).rounded())
        self.limitPerNight = limitPerNight ?? Double(type.limitPerNight)
        self.portion = portion
        self.icon = type.displayIcon
        self.time = time
    }
}

extension LoggedDrink {
    private enum CodingKeys: String, CodingKey {
        case id, typeID, name, grams, kcal, priceDenars, limitPerNight, time, portion, icon
    }

    // Drinks saved before custom sizes existed have no portion: they were normal size.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        typeID = try c.decode(UUID.self, forKey: .typeID)
        name = try c.decode(String.self, forKey: .name)
        grams = try c.decode(Double.self, forKey: .grams)
        kcal = try c.decode(Int.self, forKey: .kcal)
        priceDenars = try c.decode(Int.self, forKey: .priceDenars)
        limitPerNight = try c.decode(Double.self, forKey: .limitPerNight)
        time = try c.decode(Date.self, forKey: .time)
        portion = try c.decodeIfPresent(Double.self, forKey: .portion) ?? 1
        icon = try c.decodeIfPresent(String.self, forKey: .icon)
    }
}

/// A rough meal size. Food slows down how fast alcohol reaches the blood.
enum MealSize: String, Codable, CaseIterable, Identifiable, Hashable {
    case snack, normal, big

    var id: String { rawValue }

    var title: String {
        switch self {
        case .snack: "Snack"
        case .normal: "Normal meal"
        case .big: "Big meal"
        }
    }

    var examples: String {
        switch self {
        case .snack: "Sandwich, chips, burek"
        case .normal: "A plate of food"
        case .big: "Heavy, fatty, a lot"
        }
    }
}

/// Something I ate tonight (or before going out). Cleared when the night ends.
struct LoggedMeal: Codable, Identifiable, Hashable {
    var id = UUID()
    var size: MealSize
    var time: Date
}

enum Phase: String, Codable {
    /// Nothing planned.
    case idle
    /// "Today I will drink": daytime reminders are on.
    case day
    /// Night Shift: counting drinks, Live Activity on the lock screen.
    case night
}

struct Settings: Codable, Hashable {
    var drinkTypes: [DrinkType]
    /// What I count in, and what "+1" on a check-in adds.
    var defaultDrinkID: UUID
    /// Minutes between drink reminders ("Did you add your drinks?"). 0 = off.
    var drinkReminderMinutes: Int
    /// Minutes between photo reminders (a photo with its quote). 0 = off.
    var photoReminderMinutes: Int
    /// Minutes between quote reminders, per colour of the wave.
    var checkIns: CheckInIntervals
    /// The quote that goes with each photo, by the photo's file name.
    var photoQuotes: [String: String]
    /// "Just right" = the top of the wave after this many drinks of this type in this many hours.
    /// Its own drink type, so changing the default drink does not change it.
    var justRightDrinkID: UUID
    var justRightCount: Int
    var justRightHours: Double
    /// What I usually eat before my "just right" night. `nil` = empty stomach.
    /// Eaten an hour before the first drink.
    var justRightMeal: MealSize?
    /// How wide the "just right" range is, in percent around that top: 15 = from 85% to 115%.
    var justRightRangePercent: Int
    /// Day Phase reminder times, as minutes after midnight.
    var dayReminderMinutes: [Int]
    /// Quotes for the day reminders and for the check-ins in each colour. Editable in settings.
    var quotes: QuoteSets
    /// The body the wave is calculated for.
    var body: Body

    var defaultDrink: DrinkType {
        drinkTypes.first { $0.id == defaultDrinkID } ?? drinkTypes[0]
    }

    var justRightDrink: DrinkType {
        drinkTypes.first { $0.id == justRightDrinkID } ?? defaultDrink
    }

    func drinkType(id: UUID) -> DrinkType? {
        drinkTypes.first { $0.id == id }
    }

    func checkInMinutes(for color: WaveColor) -> Int {
        checkIns[color]
    }

    static let standard: Settings = {
        let beer = DrinkType(id: UUID(), name: "Beer", sizeLiters: 0.5, abvPercent: 5, kcal: 215, priceDenars: 150, limitPerNight: 6)
        let wine = DrinkType(id: UUID(), name: "Wine", sizeLiters: 0.15, abvPercent: 12, kcal: 125, priceDenars: 200, limitPerNight: 5)
        let shot = DrinkType(id: UUID(), name: "Shot", sizeLiters: 0.05, abvPercent: 40, kcal: 110, priceDenars: 120, limitPerNight: 4)
        return Settings(
            drinkTypes: [beer, wine, shot],
            defaultDrinkID: beer.id,
            drinkReminderMinutes: 15,
            photoReminderMinutes: 30,
            checkIns: .standard,
            photoQuotes: [:],
            justRightDrinkID: beer.id,
            justRightCount: 5,
            justRightHours: 3,
            justRightMeal: .normal,
            justRightRangePercent: 15,
            dayReminderMinutes: [12 * 60, 16 * 60, 19 * 60, 21 * 60],
            quotes: .samples,
            body: .me
        )
    }()
}

/// Minutes between check-ins for each colour. The higher the wave, the more often.
struct CheckInIntervals: Codable, Hashable {
    var blue: Int
    var green: Int
    var yellow: Int
    var red: Int

    static let standard = CheckInIntervals(blue: 20, green: 15, yellow: 10, red: 10)

    subscript(color: WaveColor) -> Int {
        get {
            switch color {
            case .blue: blue
            case .green: green
            case .yellow: yellow
            case .red: red
            }
        }
        set {
            switch color {
            case .blue: blue = newValue
            case .green: green = newValue
            case .yellow: yellow = newValue
            case .red: red = newValue
            }
        }
    }
}

/// Which notifications a quote is for.
enum QuoteCategory: String, Codable, CaseIterable, Identifiable, Hashable {
    case day, blue, green, yellow, red

    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: "Day"
        case .blue: "Blue"
        case .green: "Green"
        case .yellow: "Yellow"
        case .red: "Red"
        }
    }

    var explanation: String {
        switch self {
        case .day: "Day Phase reminders, to get in the mood for a good night."
        case .blue: "Check-ins while I'm warming up, below just right."
        case .green: "Check-ins while I'm just right: stay here."
        case .yellow: "Check-ins while I'm heading overboard: slow down."
        case .red: "Check-ins while I'm overboard: stop for now."
        }
    }

    init(_ color: WaveColor) {
        switch color {
        case .blue: self = .blue
        case .green: self = .green
        case .yellow: self = .yellow
        case .red: self = .red
        }
    }
}

/// One list of quotes per category.
struct QuoteSets: Codable, Hashable {
    var day: [String]
    var blue: [String]
    var green: [String]
    var yellow: [String]
    var red: [String]

    subscript(category: QuoteCategory) -> [String] {
        get {
            switch category {
            case .day: day
            case .blue: blue
            case .green: green
            case .yellow: yellow
            case .red: red
            }
        }
        set {
            switch category {
            case .day: day = newValue
            case .blue: blue = newValue
            case .green: green = newValue
            case .yellow: yellow = newValue
            case .red: red = newValue
            }
        }
    }

    var totalCount: Int { day.count + blue.count + green.count + yellow.count + red.count }

    /// Placeholder quotes to start with. Replace them in Settings › Quotes.
    static let samples = QuoteSets(
        day: [
            "Tonight's plan: just right, then stop.",
            "Eat something before you go out.",
            "Decide now, not after the fourth beer.",
            "Remember how the morning felt last time?",
        ],
        blue: [
            "Hey, remember this.",
            "Slow night, good night.",
            "Water first. Then decide.",
            "You don't need to keep up with anyone.",
        ],
        green: [
            "This is the good part. Stay here.",
            "You feel great. That's the point.",
            "One more won't make it better.",
            "Nobody ever said: I wish I had one more.",
        ],
        yellow: [
            "The wave is still coming.",
            "You haven't felt the last one yet.",
            "Wait. Then decide.",
            "Slow down now, thank yourself tomorrow.",
        ],
        red: [
            "You don't need the next one. You want it.",
            "Tomorrow-you is watching.",
            "Go home a legend, not a story.",
            "Water and food. Now.",
        ]
    )
}

// Decoding with defaults, so a saved file from an older version of the app still loads
// when new settings are added later.
extension Settings {
    private enum CodingKeys: String, CodingKey {
        case drinkTypes, defaultDrinkID, checkIns, drinkReminderMinutes, photoReminderMinutes, photoQuotes
        case justRightDrinkID, justRightCount, justRightHours, justRightMeal, justRightRangePercent
        case dayReminderMinutes, quoteGroups, body
        // Older versions:
        case checkInMinutes, checkInYellowMinutes, checkInRedMinutes, quotes, quoteSets
    }

    /// The earlier quote lists: green meant low, yellow meant just right, red meant above.
    private struct OldQuoteSets: Codable, Hashable {
        var day: [String]
        var green: [String]
        var yellow: [String]
        var red: [String]
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = Settings.standard
        let types = try c.decodeIfPresent([DrinkType].self, forKey: .drinkTypes) ?? []
        drinkTypes = types.isEmpty ? fallback.drinkTypes : types
        defaultDrinkID = try c.decodeIfPresent(UUID.self, forKey: .defaultDrinkID) ?? drinkTypes[0].id

        drinkReminderMinutes = try c.decodeIfPresent(Int.self, forKey: .drinkReminderMinutes) ?? fallback.drinkReminderMinutes
        photoReminderMinutes = try c.decodeIfPresent(Int.self, forKey: .photoReminderMinutes) ?? fallback.photoReminderMinutes
        photoQuotes = try c.decodeIfPresent([String: String].self, forKey: .photoQuotes) ?? [:]

        if let intervals = try c.decodeIfPresent(CheckInIntervals.self, forKey: .checkIns) {
            checkIns = intervals
        } else {
            // Earlier: low (now blue), just right (now green), above (now yellow and red).
            var intervals = CheckInIntervals.standard
            if let low = try c.decodeIfPresent(Int.self, forKey: .checkInMinutes) { intervals.blue = low }
            if let mid = try c.decodeIfPresent(Int.self, forKey: .checkInYellowMinutes) { intervals.green = mid }
            if let high = try c.decodeIfPresent(Int.self, forKey: .checkInRedMinutes) {
                intervals.yellow = high
                intervals.red = high
            }
            checkIns = intervals
        }

        // Earlier versions used the default drink for "just right". Keep the beer if there is one.
        let types2 = drinkTypes
        let beerID = types2.first { $0.name.lowercased() == "beer" }?.id
        justRightDrinkID = try c.decodeIfPresent(UUID.self, forKey: .justRightDrinkID) ?? beerID ?? defaultDrinkID
        justRightCount = try c.decodeIfPresent(Int.self, forKey: .justRightCount) ?? fallback.justRightCount
        justRightHours = try c.decodeIfPresent(Double.self, forKey: .justRightHours) ?? fallback.justRightHours
        if c.contains(.justRightMeal) {
            justRightMeal = try c.decodeIfPresent(MealSize.self, forKey: .justRightMeal)
        } else {
            justRightMeal = fallback.justRightMeal
        }
        justRightRangePercent = try c.decodeIfPresent(Int.self, forKey: .justRightRangePercent) ?? fallback.justRightRangePercent
        dayReminderMinutes = try c.decodeIfPresent([Int].self, forKey: .dayReminderMinutes) ?? fallback.dayReminderMinutes

        body = ((try? c.decodeIfPresent(Body.self, forKey: .body)) ?? nil) ?? fallback.body

        if let groups = try c.decodeIfPresent(QuoteSets.self, forKey: .quoteGroups) {
            quotes = groups
        } else if let old = try? c.decodeIfPresent(OldQuoteSets.self, forKey: .quoteSets) {
            if old == Self.oldSetSamples {
                quotes = fallback.quotes
            } else {
                // Keep my own quotes, moved to the new colours.
                quotes = QuoteSets(day: old.day, blue: old.green, green: old.yellow, yellow: fallback.quotes.yellow, red: old.red)
            }
        } else if let oldList = try? c.decodeIfPresent([String].self, forKey: .quotes),
                  oldList != Self.oldSampleQuotes {
            // The first version had one list for everything. Keep it for the day and blue.
            var sets = fallback.quotes
            sets.day = oldList
            sets.blue = oldList
            quotes = sets
        } else {
            quotes = fallback.quotes
        }
    }

    /// Samples of the first version's single quote list.
    private static let oldSampleQuotes = [
        "Hey, remember this.",
        "You don't need the next one. You want it.",
        "Tomorrow-you is watching.",
        "Water first. Then decide.",
        "Remember how the morning felt last time?",
        "Nobody ever said: I wish I had one more.",
        "The best part of the night is now, not after the next shot.",
        "Slow night, good night.",
    ]

    /// Samples of the second version's per-colour lists. If they were never changed,
    /// the new samples replace them.
    private static let oldSetSamples = OldQuoteSets(
        day: [
            "Tonight's plan: just right, then stop.",
            "Eat something before you go out.",
            "Decide now, not after the fourth beer.",
            "Remember how the morning felt last time?",
        ],
        green: [
            "Hey, remember this.",
            "Slow night, good night.",
            "Water first. Then decide.",
            "You don't need to keep up with anyone.",
        ],
        yellow: [
            "This is the good part. Stay here.",
            "You feel great. That's the point.",
            "One more won't make it better.",
            "Nobody ever said: I wish I had one more.",
        ],
        red: [
            "The wave is still coming.",
            "You don't need the next one. You want it.",
            "Tomorrow-you is watching.",
            "Go home a legend, not a story.",
        ]
    )

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(drinkTypes, forKey: .drinkTypes)
        try c.encode(defaultDrinkID, forKey: .defaultDrinkID)
        try c.encode(checkIns, forKey: .checkIns)
        try c.encode(drinkReminderMinutes, forKey: .drinkReminderMinutes)
        try c.encode(photoReminderMinutes, forKey: .photoReminderMinutes)
        try c.encode(photoQuotes, forKey: .photoQuotes)
        try c.encode(justRightDrinkID, forKey: .justRightDrinkID)
        try c.encode(justRightCount, forKey: .justRightCount)
        try c.encode(justRightHours, forKey: .justRightHours)
        // Written even when empty (nil = empty stomach), so it does not fall back to the default.
        try c.encode(justRightMeal, forKey: .justRightMeal)
        try c.encode(justRightRangePercent, forKey: .justRightRangePercent)
        try c.encode(dayReminderMinutes, forKey: .dayReminderMinutes)
        try c.encode(quotes, forKey: .quoteGroups)
        try c.encode(body, forKey: .body)
    }
}

/// The app's clock. Normally it is just the real time. For testing it can run faster:
/// at 10× speed, 20 minutes in the app pass in 2 real minutes.
///
/// All app logic (drink times, the wave, reminders) uses this "app time".
/// Things iOS runs on its own (notification triggers, the Live Activity countdown)
/// are converted back to real time.
struct TestClock: Codable, Hashable {
    var speed: Double = 1
    var anchorReal = Date(timeIntervalSince1970: 0)
    var anchorApp = Date(timeIntervalSince1970: 0)

    /// App time at a real moment.
    func now(_ real: Date = Date()) -> Date {
        anchorApp.addingTimeInterval(real.timeIntervalSince(anchorReal) * speed)
    }

    /// The real moment when the app clock shows `appTime`.
    func realDate(for appTime: Date) -> Date {
        anchorReal.addingTimeInterval(appTime.timeIntervalSince(anchorApp) / speed)
    }

    /// How many real seconds a stretch of app time takes.
    func realSeconds(_ appSeconds: TimeInterval) -> TimeInterval {
        appSeconds / speed
    }

    /// How far app time is ahead of real time.
    var offset: TimeInterval {
        now().timeIntervalSince(Date())
    }

    var isFast: Bool { speed != 1 }

    mutating func setSpeed(_ newSpeed: Double) {
        let real = Date()
        let app = now(real)
        anchorReal = real
        anchorApp = app
        speed = newSpeed
    }

    /// Brings app time back to real time, keeping the speed.
    mutating func catchUpWithRealTime() {
        let real = Date()
        anchorReal = real
        anchorApp = real
    }
}

/// Everything the app remembers. Saved as one JSON file.
struct AppState: Codable, Hashable {
    var settings: Settings
    var phase: Phase
    var dayStartedAt: Date?
    var nightStartedAt: Date?
    /// Tonight's drinks. Cleared when the night ends. No history is kept.
    var drinks: [LoggedDrink]
    /// Tonight's meals, including dinner before going out. Cleared when the night ends.
    var meals: [LoggedMeal] = []
    /// Normal time, or faster for testing.
    var clock = TestClock()

    static let initial = AppState(settings: .standard, phase: .idle, dayStartedAt: nil, nightStartedAt: nil, drinks: [])

    /// The current app time.
    var now: Date { clock.now() }
}

extension AppState {
    private enum CodingKeys: String, CodingKey {
        case settings, phase, dayStartedAt, nightStartedAt, drinks, meals, clock
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        settings = try c.decodeIfPresent(Settings.self, forKey: .settings) ?? .standard
        phase = try c.decodeIfPresent(Phase.self, forKey: .phase) ?? .idle
        dayStartedAt = try c.decodeIfPresent(Date.self, forKey: .dayStartedAt)
        nightStartedAt = try c.decodeIfPresent(Date.self, forKey: .nightStartedAt)
        drinks = try c.decodeIfPresent([LoggedDrink].self, forKey: .drinks) ?? []
        meals = try c.decodeIfPresent([LoggedMeal].self, forKey: .meals) ?? []
        clock = try c.decodeIfPresent(TestClock.self, forKey: .clock) ?? TestClock()
    }
}
