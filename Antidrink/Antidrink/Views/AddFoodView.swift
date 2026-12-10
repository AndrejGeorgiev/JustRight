import SwiftUI

/// Log a meal and when I ate it. Food slows down how fast alcohol reaches the blood,
/// so the wave comes later and peaks lower.
struct AddFoodView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    @State private var size: MealSize = .normal
    /// How long ago I ate. Only the past can be picked: 0 = now.
    @State private var minutesAgo = 0
    /// "Now" when the screen opened. The choices count back from here.
    @State private var openedAt: Date?

    private var now: Date { openedAt ?? model.state.now }

    private var time: Date { now.addingTimeInterval(-Double(minutesAgo) * 60) }

    /// In 15-minute steps, back to 6 hours before the night started (dinner before going out).
    private var choices: [Int] {
        let earliest = (model.state.nightStartedAt ?? now).addingTimeInterval(-6 * 3600)
        let maxMinutes = min(max(Int(now.timeIntervalSince(earliest) / 60), 0), 12 * 60)
        return Array(stride(from: 0, through: maxMinutes, by: 15))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(spacing: 10) {
                        ForEach(MealSize.allCases) { meal in
                            mealRow(meal)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        SectionLabel(text: "When did you eat?")
                        Picker("When", selection: $minutesAgo) {
                            ForEach(choices, id: \.self) { minutes in
                                Text(label(minutesAgo: minutes)).tag(minutes)
                            }
                        }
                        .pickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                    }

                    preview
                }
                .padding(16)
            }
            .safeAreaInset(edge: .bottom) {
                Button("Add \(size.title.lowercased())") {
                    model.addMeal(size, at: time)
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
            .background(Theme.background)
            .navigationTitle("Add food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if openedAt == nil { openedAt = model.state.now }
        }
    }

    private func label(minutesAgo minutes: Int) -> String {
        guard minutes > 0 else { return "Now" }
        let at = now.addingTimeInterval(-Double(minutes) * 60)
        return "\(Format.time(at)) · \(Format.minutes(minutes)) ago"
    }

    private func mealRow(_ meal: MealSize) -> some View {
        Button {
            size = meal
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "fork.knife")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 40, height: 40)
                    .background(Theme.cardRaised, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(meal.title)
                        .font(.system(size: 17, weight: .bold))
                    Text("\(meal.examples) · effect for \(Format.minutes(Int(meal.duration / 60)))")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer()
            }
            .padding(12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(meal == size ? Color.white : .clear, lineWidth: 2)
            }
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(meal == size ? .isSelected : [])
    }

    private var preview: some View {
        let now = model.state.now
        let before = NightSummary(state: model.state, at: now)
        var withMeal = model.state
        withMeal.meals.append(LoggedMeal(size: size, time: min(time, now)))
        let after = NightSummary(state: withMeal, at: now)

        return VStack(alignment: .leading, spacing: 6) {
            SectionLabel(text: "What it changes")
            Text(nextDrinkText(before: before, after: after))
                .font(.system(size: 15))
                .foregroundStyle(Color.white.opacity(0.85))
            HStack(spacing: 6) {
                Circle().fill(after.color.color).frame(width: 8, height: 8)
                Text("Colour with this meal: \(after.color.label.lowercased())")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(after.color.color)
            }
            Text("Food only slows the alcohol down. It does not make it go away.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }

    private func nextDrinkText(before: NightSummary, after: NightSummary) -> String {
        func text(_ s: NightSummary) -> String {
            guard let m = s.minutesToNextDrink else { return "not tonight" }
            return m == 0 ? "now" : "in \(Format.minutes(m))"
        }
        let a = text(before), b = text(after)
        return a == b ? "Next drink: \(b) (no change yet)." : "Next drink: \(b) instead of \(a)."
    }
}
