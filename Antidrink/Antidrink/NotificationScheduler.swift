import Foundation
import UserNotifications

/// Plans the local notifications. Everything is local, no server is involved.
///
/// During the Night Shift there are three kinds:
/// - Drink reminder: "Did you add your drinks?" at a fixed interval. Tapping it opens Add drink.
/// - Photo reminder: one of my photos with its own quote, at a fixed interval.
/// - Quote reminder: a quote and the wave message, more often the higher the wave.
/// During the Day Phase there are the day reminders at fixed times.
///
/// Every time something changes, all pending notifications are removed and planned again
/// from the current state. That keeps them simple and always in line with the settings.
///
/// All planning happens in app time (which can run faster for testing). Only the triggers
/// handed to iOS are converted to real time.
@MainActor
final class NotificationScheduler {
    /// Set on drink reminders: tapping one opens the Add drink screen.
    static let openAddKey = "openAddDrink"
    /// Set on photo reminders: the photo's file name. Tapping one shows the photo big in the app.
    static let photoKey = "photo"
    // Buttons of the earlier check-in. Kept so taps on old notifications still work.
    static let addAction = "ADD_ONE"
    static let noAction = "NO"

    /// Plan this far ahead (app time). Everything is planned again on every change anyway.
    private static let horizon: TimeInterval = 6 * 3600
    /// iOS keeps at most 64 pending notifications per app. Each kind gets its share.
    private static let maxDrinkReminders = 24
    private static let maxPhotoReminders = 12
    private static let maxQuoteReminders = 24
    /// Never closer together than this (app time).
    private static let minimumGap: TimeInterval = 5 * 60
    /// Two notifications closer than this get pulled apart, so they do not arrive together.
    private static let clash: TimeInterval = 3 * 60

    private let center = UNUserNotificationCenter.current()

    @discardableResult
    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func sync(_ state: AppState, photos: PhotoLibrary) async {
        // Replace only the planned reminders. Test notifications ("test-…") stay untouched.
        let planned = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { !$0.hasPrefix("test-") }
        center.removePendingNotificationRequests(withIdentifiers: planned)
        // No buttons on any notification any more.
        center.setNotificationCategories([])

        switch state.phase {
        case .idle:
            center.removeAllDeliveredNotifications()
        case .day:
            await scheduleDayReminders(state, photos: photos)
        case .night:
            await scheduleNight(state, photos: photos)
        }
    }

    // MARK: - Night Shift

    private func scheduleNight(_ state: AppState, photos: PhotoLibrary) async {
        let clock = state.clock
        let now = clock.now()
        let end = now.addingTimeInterval(Self.horizon)
        let settings = state.settings
        var taken: [Date] = []

        /// Moves a time a little later while it clashes with one already planned.
        func free(_ time: Date) -> Date {
            var t = time
            while taken.contains(where: { abs($0.timeIntervalSince(t)) < Self.clash }) {
                t = t.addingTimeInterval(Self.clash + 60)
            }
            return t
        }

        func add(_ id: String, _ content: UNNotificationContent, at time: Date) async {
            let seconds = max(clock.realSeconds(time.timeIntervalSince(now)), 1)
            #if DEBUG
            print("Antidrink: \(id) at +\(Int(time.timeIntervalSince(now) / 60)) min (\(Int(seconds)) s real): \(content.title) / \(content.body)")
            #endif
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }

        // 1. Drink reminders: a fixed rhythm, planned first so the others move around them.
        if settings.drinkReminderMinutes > 0 {
            let gap = max(TimeInterval(settings.drinkReminderMinutes * 60), Self.minimumGap)
            var time = now
            for i in 0..<Self.maxDrinkReminders {
                time = time.addingTimeInterval(gap)
                guard time <= end else { break }
                taken.append(time)
                await add("drink-\(i)", drinkReminderContent(), at: time)
            }
        }

        // 2. Photo reminders: each photo with its own quote, taking turns.
        let photoList = photos.photos.shuffled()
        if settings.photoReminderMinutes > 0, !photoList.isEmpty {
            let gap = max(TimeInterval(settings.photoReminderMinutes * 60), Self.minimumGap)
            var time = now
            for i in 0..<Self.maxPhotoReminders {
                time = time.addingTimeInterval(gap)
                guard time <= end else { break }
                let at = free(time)
                taken.append(at)
                let photo = photoList[i % photoList.count]
                await add("photo-\(i)", photoReminderContent(photo, settings: settings, photos: photos), at: at)
            }
        }

        // 3. Quote reminders: the higher the wave, the more often. Without new drinks the wave
        // is known in advance, so each one already carries the message for its moment.
        var quotes = QuotePicker(settings.quotes)
        var time = now
        var color = NightSummary(state: state, at: now).color
        for i in 0..<Self.maxQuoteReminders {
            time = time.addingTimeInterval(max(TimeInterval(settings.checkInMinutes(for: color) * 60), Self.minimumGap))
            guard time <= end else { break }
            let at = free(time)
            taken.append(at)
            let summary = NightSummary(state: state, at: at)
            color = summary.color
            await add("quote-\(i)", quoteReminderContent(summary, quote: quotes.next(QuoteCategory(color))), at: at)
        }
    }

    private func drinkReminderContent() -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Did you add your drinks?"
        content.body = "Tap to add what you had."
        content.sound = .default
        content.threadIdentifier = "drink"
        content.userInfo = [Self.openAddKey: true]
        return content
    }

    private func photoReminderContent(_ photo: URL, settings: Settings, photos: PhotoLibrary) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Hey, remember this."
        // The photo's own quote; without one, the title says it all.
        content.body = Self.ownQuote(for: photo, settings: settings) ?? ""
        content.sound = .default
        content.threadIdentifier = "photo"
        content.attachments = attachment(photo, photos: photos)
        content.userInfo = [Self.photoKey: photo.lastPathComponent]
        return content
    }

    /// The message follows the wave at the moment the reminder arrives.
    private func quoteReminderContent(_ summary: NightSummary, quote: String?) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.sound = .default
        content.threadIdentifier = "quote"
        let quoteLine = quote ?? "Hey, remember this."
        let wait = summary.minutesToNextDrink.flatMap { $0 > 0 ? "No drink for \(Format.minutes($0)). " : nil } ?? ""

        switch summary.color {
        case .blue:
            content.title = "Warming up"
            content.body = quoteLine
        case .green:
            content.title = "Just right. Stay here."
            content.body = quoteLine
        case .yellow:
            if let minutes = summary.minutesToJustRight {
                content.title = "Slow down. Overboard in \(Format.minutes(minutes))."
            } else {
                content.title = "Slow down. You're heading overboard."
            }
            content.body = wait + quoteLine
        case .red:
            content.title = "OVERBOARD. Stop for now."
            content.body = wait + quoteLine
        }
        return content
    }

    /// The quote I wrote for a photo, if any.
    static func ownQuote(for photo: URL, settings: Settings) -> String? {
        let text = settings.photoQuotes[photo.lastPathComponent]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return text.isEmpty ? nil : text
    }

    /// The quote I wrote for a photo, or a default one.
    static func quote(for photo: URL, settings: Settings) -> String {
        ownQuote(for: photo, settings: settings) ?? "Hey, remember this."
    }

    // MARK: - Day reminders

    private func scheduleDayReminders(_ state: AppState, photos: PhotoLibrary) async {
        let clock = state.clock
        let now = clock.now()
        let times = state.settings.dayReminderMinutes.sorted()
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: now)
        var quotes = QuotePicker(state.settings.quotes)
        let photoList = photos.photos.shuffled()

        for (index, minutes) in times.enumerated() {
            guard let fireDate = calendar.date(byAdding: .minute, value: minutes, to: startOfDay), fireDate > now else {
                continue
            }
            let photo = photoList.isEmpty ? nil : photoList[index % photoList.count]
            let content = dayReminderContent(state.settings, index: index, count: times.count,
                                             quote: quotes.next(.day), photo: photo, photos: photos)
            let seconds = max(clock.realSeconds(fireDate.timeIntervalSince(now)), 1)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: "day-\(index)", content: content, trigger: trigger))
        }
    }

    /// The reminders get stronger towards the evening: first the plan, then quotes,
    /// the last two come with a photo and its quote.
    private func dayReminderContent(_ settings: Settings, index: Int, count: Int, quote: String?,
                                    photo: URL?, photos: PhotoLibrary) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.sound = .default
        content.threadIdentifier = "day"
        let unit = NightSummary.plural(settings.justRightDrink.name)
        let hours = Format.count(settings.justRightHours)
        let quoteLine = quote ?? "Hey, remember this."
        let fromEnd = count - 1 - index

        if index == 0 && count > 1 {
            content.title = "Tonight's plan"
            content.body = "\(settings.justRightCount) \(unit) in \(hours) hours is just right. Decide it now."
        } else if fromEnd <= 1, let photo {
            content.title = fromEnd == 0 ? "Hey, remember this." : "Remember your plan"
            content.body = Self.quote(for: photo, settings: settings)
            content.attachments = attachment(photo, photos: photos)
            content.userInfo = [Self.photoKey: photo.lastPathComponent]
        } else {
            content.title = "Remember your plan"
            content.body = "\(quoteLine) Just right: \(settings.justRightCount) \(unit) in \(hours) hours."
        }
        return content
    }

    // MARK: - Test notifications (Settings › Testing)

    func sendTestDrinkReminder(in seconds: TimeInterval) async {
        await sendTest(drinkReminderContent(), in: seconds)
    }

    func sendTestPhotoReminder(_ state: AppState, photos: PhotoLibrary, in seconds: TimeInterval) async {
        guard let photo = photos.randomPhoto() else { return }
        await sendTest(photoReminderContent(photo, settings: state.settings, photos: photos), in: seconds)
    }

    func sendTestQuoteReminder(_ state: AppState, in seconds: TimeInterval) async {
        let summary = NightSummary(state: state, at: state.now)
        let quote = state.settings.quotes[QuoteCategory(summary.color)].randomElement()
        await sendTest(quoteReminderContent(summary, quote: quote), in: seconds)
    }

    /// The last (strongest) day reminder.
    func sendTestDayReminder(_ state: AppState, photos: PhotoLibrary, in seconds: TimeInterval) async {
        let count = max(state.settings.dayReminderMinutes.count, 2)
        let content = dayReminderContent(state.settings, index: count - 1, count: count,
                                         quote: state.settings.quotes.day.randomElement(),
                                         photo: photos.randomPhoto(), photos: photos)
        await sendTest(content, in: seconds)
    }

    private func sendTest(_ content: UNNotificationContent, in seconds: TimeInterval) async {
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let id = "test-\(UUID().uuidString)"
        do {
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        } catch {
            print("Antidrink: test notification refused: \(error)")
        }
        #if DEBUG
        let settings = await center.notificationSettings()
        let pending = await center.pendingNotificationRequests()
        print("Antidrink: test '\(content.title)' auth=\(settings.authorizationStatus.rawValue) alert=\(settings.alertSetting.rawValue) lock=\(settings.lockScreenSetting.rawValue) pending=\(pending.count) mine=\(pending.contains { $0.identifier == id })")
        try? await Task.sleep(for: .seconds(seconds + 2))
        let delivered = await center.deliveredNotifications()
        print("Antidrink: test '\(content.title)' delivered=\(delivered.contains { $0.request.identifier == id })")
        #endif
    }

    // MARK: - Quotes

    /// Hands out quotes per category in a shuffled order, so the same one does not come twice in a row.
    private struct QuotePicker {
        private var lists: [QuoteCategory: [String]] = [:]
        private var positions: [QuoteCategory: Int] = [:]

        init(_ sets: QuoteSets) {
            for category in QuoteCategory.allCases {
                lists[category] = sets[category].filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.shuffled()
            }
        }

        mutating func next(_ category: QuoteCategory) -> String? {
            guard let list = lists[category], !list.isEmpty else { return nil }
            let i = positions[category, default: 0]
            positions[category] = i + 1
            return list[i % list.count]
        }
    }

    // MARK: - Pictures

    private func attachment(_ photo: URL, photos: PhotoLibrary) -> [UNNotificationAttachment] {
        guard let copy = photos.temporaryCopy(of: photo) else {
            print("Antidrink: could not copy \(photo.lastPathComponent)")
            return []
        }
        do {
            return [try UNNotificationAttachment(identifier: UUID().uuidString, url: copy)]
        } catch {
            print("Antidrink: could not attach \(photo.lastPathComponent): \(error)")
            return []
        }
    }
}
