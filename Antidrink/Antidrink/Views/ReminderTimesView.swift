import SwiftUI

/// Day Phase reminder times. Add, change and delete them.
struct ReminderTimesView: View {
    @EnvironmentObject private var model: AppModel

    private var times: [Int] { model.state.settings.dayReminderMinutes.sorted() }

    var body: some View {
        List {
            Section {
                ForEach(Array(times.enumerated()), id: \.offset) { index, minutes in
                    DatePicker(
                        label(for: index),
                        selection: Binding(
                            get: { date(from: minutes) },
                            set: { newDate in replace(at: index, with: newDate) }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                }
                .onDelete { offsets in
                    let remaining = times.enumerated().filter { !offsets.contains($0.offset) }.map(\.element)
                    model.updateSettings { $0.dayReminderMinutes = remaining }
                }

                Button("Add reminder") {
                    let next = min((times.last ?? 17 * 60) + 60, 23 * 60 + 30)
                    model.updateSettings { $0.dayReminderMinutes = (times + [next]).sorted() }
                }
            } footer: {
                Text("The first one reminds you of the plan. The last two come with a photo. Swipe left to delete.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Day reminders")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func label(for index: Int) -> String {
        if index == 0 && times.count > 1 { return "Plan" }
        if index >= times.count - 2 { return "With photo" }
        return "Quote"
    }

    private func date(from minutes: Int) -> Date {
        Calendar.current.date(byAdding: .minute, value: minutes, to: Calendar.current.startOfDay(for: .now)) ?? .now
    }

    private func replace(at index: Int, with date: Date) {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        let minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        var updated = times
        updated[index] = minutes
        model.updateSettings { $0.dayReminderMinutes = updated.sorted() }
    }
}
