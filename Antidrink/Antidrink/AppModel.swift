import SwiftUI
import UIKit
import WidgetKit

/// The app's brain. Holds the state, saves it, and keeps the Live Activity, the
/// notifications and the home-screen widget in line with it.
@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published private(set) var state: AppState
    @Published var showingAddDrink = false
    @Published var showingSettings = false
    @Published var showingAddFood = false
    /// A photo shown full screen (after tapping a photo reminder).
    @Published var shownPhoto: ShownPhoto?

    struct ShownPhoto: Identifiable {
        let name: String
        var id: String { name }
    }

    let photos = PhotoLibrary()
    private let liveActivity = LiveActivityController()
    private let notifications = NotificationScheduler()

    private init() {
        state = Store.load()
        #if DEBUG
        applyDebugLaunchArguments()
        #endif
        expireOldDayPhase()
    }

    // MARK: - Day Phase

    func startDay() {
        state.phase = .day
        state.dayStartedAt = state.now
        commit()
        Task {
            await notifications.requestAuthorization()
            await sync()
        }
    }

    func stopDay() {
        state.phase = .idle
        state.dayStartedAt = nil
        commit()
        Task { await sync() }
    }

    /// The next day reminder still to come today, if any.
    var nextDayReminder: Date? {
        let calendar = Calendar.current
        let now = state.now
        let start = calendar.startOfDay(for: now)
        return state.settings.dayReminderMinutes.sorted()
            .compactMap { calendar.date(byAdding: .minute, value: $0, to: start) }
            .first { $0 > now }
    }

    // MARK: - Night Shift

    func startNight() {
        state.phase = .night
        state.nightStartedAt = state.now
        state.dayStartedAt = nil
        state.drinks = []
        state.meals = []
        commit()
        Task {
            await notifications.requestAuthorization()
            await sync()
        }
    }

    /// Ends the night. Nothing is kept: no history.
    func endNight() {
        state.phase = .idle
        state.nightStartedAt = nil
        state.drinks = []
        state.meals = []
        // A fast test clock may have run ahead; the next night starts on real time again.
        state.clock.catchUpWithRealTime()
        commit()
        Task { await sync() }
    }

    func addDrinks(_ type: DrinkType, sizeLiters: Double? = nil, limitPerNight: Double? = nil, count: Int, minutesAgo: Int) {
        let time = state.now.addingTimeInterval(-Double(minutesAgo) * 60)
        for _ in 0..<max(count, 1) {
            state.drinks.append(LoggedDrink(type: type, sizeLiters: sizeLiters, limitPerNight: limitPerNight, time: time))
        }
        state.drinks.sort { $0.time < $1.time }
        commit()
        Task { await sync() }
    }

    func addMeal(_ size: MealSize, at time: Date) {
        state.meals.append(LoggedMeal(size: size, time: min(time, state.now)))
        state.meals.sort { $0.time < $1.time }
        commit()
        Task { await sync() }
    }

    func deleteMeal(_ id: UUID) {
        state.meals.removeAll { $0.id == id }
        commit()
        Task { await sync() }
    }

    func deleteDrink(_ id: UUID) {
        state.drinks.removeAll { $0.id == id }
        commit()
        Task { await sync() }
    }

    // MARK: - Check-in buttons (the app may be in the background here)

    func checkInAddedDrink() async {
        guard state.phase == .night else { return }
        state.drinks.append(LoggedDrink(type: state.settings.defaultDrink, time: state.now))
        commit()
        await sync()
    }

    func checkInAnsweredNo() async {
        guard state.phase == .night else { return }
        await sync()
    }

    // MARK: - Settings

    func updateSettings(_ change: (inout Settings) -> Void) {
        change(&state.settings)
        if state.settings.drinkTypes.isEmpty {
            state.settings.drinkTypes = Settings.standard.drinkTypes
        }
        if state.settings.drinkType(id: state.settings.defaultDrinkID) == nil {
            state.settings.defaultDrinkID = state.settings.drinkTypes[0].id
        }
        if state.settings.drinkType(id: state.settings.justRightDrinkID) == nil {
            state.settings.justRightDrinkID = state.settings.defaultDrinkID
        }
        commit()
        syncSoon()
    }

    private var pendingSync: Task<Void, Never>?

    /// Settings can change on every keystroke (quotes, prices). Wait until typing pauses
    /// before planning all notifications again.
    private func syncSoon() {
        pendingSync?.cancel()
        pendingSync = Task {
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { return }
            await sync()
        }
    }

    // MARK: - Testing

    /// Makes app time run faster (1 = normal). Everything follows: the wave, the countdown,
    /// the check-ins and the day reminders.
    func setTestSpeed(_ speed: Double) {
        state.clock.setSpeed(speed)
        commit()
        Task { await sync() }
    }

    /// Puts app time back on real time.
    func resetTestClock() {
        state.clock.setSpeed(1)
        state.clock.catchUpWithRealTime()
        commit()
        Task { await sync() }
    }

    /// Test notifications: each arrives after 5 seconds, to see what it looks like.
    func sendTestDrinkReminder() {
        Task {
            await notifications.requestAuthorization()
            await notifications.sendTestDrinkReminder(in: 5)
        }
    }

    func sendTestPhotoReminder() {
        Task {
            await notifications.requestAuthorization()
            await notifications.sendTestPhotoReminder(state, photos: photos, in: 5)
        }
    }

    func sendTestQuoteReminder() {
        Task {
            await notifications.requestAuthorization()
            await notifications.sendTestQuoteReminder(state, in: 5)
        }
    }

    /// Tapping a photo reminder shows that photo big, with its quote.
    func showPhoto(named name: String) {
        showingSettings = false
        showingAddDrink = false
        showingAddFood = false
        shownPhoto = ShownPhoto(name: name)
    }

    /// Tapping a drink reminder opens the app on Add drink.
    func openAddDrinkFromReminder() {
        guard state.phase == .night else { return }
        showingSettings = false
        showingAddFood = false
        showingAddDrink = true
    }

    /// Sends the strongest day reminder (with a picture) in a few seconds.
    func sendTestDayReminder() {
        Task {
            await notifications.requestAuthorization()
            await notifications.sendTestDayReminder(state, photos: photos, in: 5)
        }
    }

    // MARK: - Keeping everything in line

    /// Called whenever the app comes to the foreground.
    func becameActive() {
        expireOldDayPhase()
        photos.reload()
        Task { await sync() }
    }

    private var syncChain: Task<Void, Never>?

    /// Updates the Live Activity and plans the notifications again.
    /// Runs one after another: a new sync waits until the one before has finished, so two
    /// never mix their notifications.
    func sync() async {
        let previous = syncChain
        let task = Task { @MainActor in
            await previous?.value
            let isActive = UIApplication.shared.applicationState == .active
            await liveActivity.sync(state, canStart: isActive)
            await notifications.sync(state, photos: photos)
        }
        syncChain = task
        await task.value
    }

    var liveActivitiesEnabled: Bool { liveActivity.areEnabled }

    private func commit() {
        Store.save(state)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// "Today I will drink" only counts for today.
    private func expireOldDayPhase() {
        if state.phase == .day, let started = state.dayStartedAt,
           !Calendar.current.isDate(started, inSameDayAs: state.now) {
            state.phase = .idle
            state.dayStartedAt = nil
            commit()
        }
    }

    #if DEBUG
    /// Only for testing from the command line:
    /// `-reset` starts fresh, `-demoNight` starts a night with a few beers already in it,
    /// `-demoScreen add|settings` opens that screen, `-speed 10` runs the clock faster,
    /// `-testReminder drink|photo|quote|day` sends that reminder after 5 seconds.
    private func applyDebugLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-reset") {
            state = .initial
            Store.save(state)
        }
        if args.contains("-demoNight") {
            let beer = state.settings.defaultDrink
            let now = state.now
            state.phase = .night
            state.nightStartedAt = now.addingTimeInterval(-100 * 60)
            state.drinks = [95, 55, 20].map { LoggedDrink(type: beer, time: now.addingTimeInterval(-Double($0) * 60)) }
            state.meals = [LoggedMeal(size: .normal, time: now.addingTimeInterval(-130 * 60))]
            Store.save(state)
        }
        if let i = args.firstIndex(of: "-demoScreen"), i + 1 < args.count {
            switch args[i + 1] {
            case "add": showingAddDrink = true
            case "settings": showingSettings = true
            case "food": showingAddFood = true
            case "photo": shownPhoto = ShownPhoto(name: "my-photo-1.jpg")
            default: break
            }
        }
        if args.contains("-demoRedNight") {
            // Five quick beers: the wave goes above "just right".
            let beer = state.settings.defaultDrink
            let now = state.now
            state.phase = .night
            state.nightStartedAt = now.addingTimeInterval(-30 * 60)
            state.drinks = [25, 20, 15, 10, 5].map { LoggedDrink(type: beer, time: now.addingTimeInterval(-Double($0) * 60)) }
            Store.save(state)
        }
        if let i = args.firstIndex(of: "-speed"), i + 1 < args.count, let speed = Double(args[i + 1]) {
            state.clock.setSpeed(speed)
            Store.save(state)
        }
        if let i = args.firstIndex(of: "-testReminder"), i + 1 < args.count {
            switch args[i + 1] {
            case "drink": sendTestDrinkReminder()
            case "photo": sendTestPhotoReminder()
            case "quote": sendTestQuoteReminder()
            case "day": sendTestDayReminder()
            default: break
            }
        }
    }
    #endif
}
