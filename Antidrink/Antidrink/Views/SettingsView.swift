import SwiftUI

/// Screen 4: drink types, default drink, check-in interval, "just right",
/// day reminder times, photos, quotes and my (fixed) body.
struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var photos: PhotoLibrary
    @Environment(\.dismiss) private var dismiss

    private var settings: Settings { model.state.settings }
    private let checkInOptions = [5, 10, 15, 20, 30, 45, 60]

    var body: some View {
        NavigationStack {
            Form {
                Section("Drink types") {
                    ForEach(settings.drinkTypes) { type in
                        NavigationLink {
                            EditDrinkTypeView(original: type, isNew: false)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(type.name)
                                    if type.id == settings.defaultDrinkID {
                                        Text("Default")
                                            .font(.caption.weight(.semibold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Theme.cardRaised, in: Capsule())
                                    }
                                }
                                Text(detail(type))
                                    .font(.footnote)
                                    .foregroundStyle(Theme.secondaryText)
                            }
                        }
                    }
                    NavigationLink("Add drink type") {
                        EditDrinkTypeView(original: newDrinkType(), isNew: true)
                    }
                    .foregroundStyle(Theme.link)
                }

                Section {
                    Picker("Default drink", selection: binding(\.defaultDrinkID)) {
                        ForEach(settings.drinkTypes) { type in
                            Text(type.name).tag(type.id)
                        }
                    }
                } footer: {
                    Text("What you count in, and what \"+1\" on a check-in adds. It does not change the wave or \"just right\".")
                }

                Section {
                    Stepper(value: binding(\.justRightCount), in: 1...20) {
                        LabeledContent("Just right", value: "\(settings.justRightCount) \(NightSummary.plural(settings.justRightDrink.name))")
                    }
                    Picker("…of", selection: binding(\.justRightDrinkID)) {
                        ForEach(settings.drinkTypes) { type in
                            Text(NightSummary.plural(type.name)).tag(type.id)
                        }
                    }
                    Stepper(value: binding(\.justRightHours), in: 0.5...10, step: 0.5) {
                        LabeledContent("…in", value: "\(Format.count(settings.justRightHours)) hours")
                    }
                    Picker("…after", selection: binding(\.justRightMeal)) {
                        Text("Empty stomach").tag(MealSize?.none)
                        ForEach(MealSize.allCases) { meal in
                            Text("A \(meal.title.lowercased())").tag(MealSize?.some(meal))
                        }
                    }
                    Picker("Range", selection: binding(\.justRightRangePercent)) {
                        ForEach([5, 10, 15, 20, 25, 30], id: \.self) { percent in
                            Text("± \(percent)%").tag(percent)
                        }
                    }
                } header: {
                    Text("Just right")
                } footer: {
                    Text("Just right is a range around the top of the wave after \(settings.justRightCount) \(NightSummary.plural(settings.justRightDrink.name)) spread over \(Format.count(settings.justRightHours)) hours, \(justRightMealText): \(settings.justRightRangePercent)% below to \(settings.justRightRangePercent)% above. Green inside it, yellow when heading above it, red above it. Log what you eat with \"Food\" on the Night Shift screen.")
                }

                Section {
                    Picker("Drink reminder", selection: binding(\.drinkReminderMinutes)) {
                        Text("Off").tag(0)
                        ForEach([10, 15, 20, 30], id: \.self) { Text("every \($0) min").tag($0) }
                    }
                    Picker("Photo reminder", selection: binding(\.photoReminderMinutes)) {
                        Text("Off").tag(0)
                        ForEach([15, 20, 30, 45, 60], id: \.self) { Text("every \($0) min").tag($0) }
                    }
                } header: {
                    Text("Night Shift reminders")
                } footer: {
                    Text("Drink reminder: \"Did you add your drinks?\", tap it to add. Photo reminder: one of your photos with its quote.")
                }

                Section {
                    checkInPicker(.blue, binding(\.checkIns.blue))
                    checkInPicker(.green, binding(\.checkIns.green))
                    checkInPicker(.yellow, binding(\.checkIns.yellow))
                    checkInPicker(.red, binding(\.checkIns.red))
                } header: {
                    Text("Quote reminders")
                } footer: {
                    Text("A quote and where the wave is. The higher the wave, the more often.")
                }

                Section("Day Phase") {
                    NavigationLink {
                        ReminderTimesView()
                    } label: {
                        LabeledContent("Reminders", value: settings.dayReminderMinutes.sorted().map { Format.clock(minutesAfterMidnight: $0) }.joined(separator: ", "))
                    }
                }

                Section("Photos & quotes") {
                    NavigationLink {
                        PhotosView()
                    } label: {
                        LabeledContent("Photos", value: "\(photos.photos.count)")
                    }
                    NavigationLink {
                        QuotesView()
                    } label: {
                        LabeledContent("Quotes", value: "\(settings.quotes.totalCount)")
                    }
                }

                Section {
                    Picker("Sex", selection: binding(\.body.sex)) {
                        ForEach(Sex.allCases) { sex in
                            Text(sex.title).tag(sex)
                        }
                    }
                    Stepper(value: binding(\.body.heightCm), in: 140...210, step: 1) {
                        LabeledContent("Height", value: "\(Int(settings.body.heightCm)) cm")
                    }
                    Stepper(value: binding(\.body.weightKg), in: 40...150, step: 1) {
                        LabeledContent("Weight", value: "\(Int(settings.body.weightKg)) kg")
                    }
                } header: {
                    Text("Me")
                } footer: {
                    Text("Only used for the wave estimate. It is an estimate, never use it to decide if you can drive.")
                }

                Section {
                    LabeledContent("Live Activities", value: model.liveActivitiesEnabled ? "On" : "Off in iOS Settings")
                    LabeledContent("Home-screen widget", value: Store.isShared ? "Gets data" : "No shared data")
                } header: {
                    Text("Status")
                } footer: {
                    if !Store.isShared {
                        Text("The App Group is not available with this signing, so the home-screen widget cannot read tonight's numbers. Everything else works.")
                    }
                }

                testingSection
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var testingSection: some View {
        let clock = model.state.clock
        return Section {
            Picker("Clock speed", selection: Binding(
                get: { clock.speed },
                set: { model.setTestSpeed($0) }
            )) {
                Text("Normal").tag(1.0)
                Text("10× faster").tag(10.0)
                Text("30× faster").tag(30.0)
                Text("60× faster").tag(60.0)
            }
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let appTime = clock.now(context.date)
                let ahead = Int(appTime.timeIntervalSince(context.date) / 60)
                LabeledContent("App time", value: ahead > 0
                    ? "\(Format.time(appTime)) (\(Format.minutes(ahead)) ahead)"
                    : Format.time(appTime))
            }
            if clock.isFast || clock.offset > 60 {
                Button("Back to normal time") { model.resetTestClock() }
            }
            Button("Send a drink reminder now") { model.sendTestDrinkReminder() }
            Button("Send a photo reminder now") { model.sendTestPhotoReminder() }
            Button("Send a quote reminder now") { model.sendTestQuoteReminder() }
            Button("Send a day reminder now") { model.sendTestDayReminder() }
        } header: {
            Text("Testing")
        } footer: {
            Text("At 10×, 20 minutes in the app pass in 2 real minutes: the wave, the countdown, the check-ins and the day reminders all run faster. The lock-screen countdown shows real time left. Test notifications arrive after 5 seconds; lock the phone to see them like at night. Long-press one to see the picture big.")
        }
    }

    private func checkInPicker(_ color: WaveColor, _ selection: Binding<Int>) -> some View {
        Picker(selection: selection) {
            ForEach(checkInOptions, id: \.self) { minutes in
                Text("every \(minutes) min").tag(minutes)
            }
        } label: {
            HStack(spacing: 8) {
                Circle().fill(color.color).frame(width: 10, height: 10)
                Text(color.label)
            }
        }
    }

    private var justRightMealText: String {
        guard let meal = settings.justRightMeal else { return "on an empty stomach" }
        return "with a \(meal.title.lowercased()) an hour before"
    }

    private func binding<Value>(_ keyPath: WritableKeyPath<Settings, Value>) -> Binding<Value> {
        Binding(
            get: { model.state.settings[keyPath: keyPath] },
            set: { value in model.updateSettings { $0[keyPath: keyPath] = value } }
        )
    }

    private func detail(_ type: DrinkType) -> String {
        "\(Format.amount(type.sizeLiters)) L · \(Format.amount(type.abvPercent))% ·\(type.kcal) kcal · \(type.priceDenars) ден · limit \(type.limitPerNight)"
    }

    private func newDrinkType() -> DrinkType {
        DrinkType(id: UUID(), name: "", sizeLiters: 0.33, abvPercent: 5, kcal: 140, priceDenars: 150, limitPerNight: 6)
    }
}
