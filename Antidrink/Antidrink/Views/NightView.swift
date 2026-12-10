import SwiftUI

/// Screen 2: the Night Shift. Countdown, the wave, calories and money, tonight's drinks.
struct NightView: View {
    @EnvironmentObject private var model: AppModel
    @State private var confirmingEnd = false

    var body: some View {
        // Recompute every 15 seconds (faster with the test clock), so the countdown,
        // colour and wave move with time.
        TimelineView(.periodic(from: .now, by: max(1, 15 / model.state.clock.speed))) { context in
            let summary = NightSummary(state: model.state, at: model.state.clock.now(context.date))
            content(summary)
        }
        .alert("End the night?", isPresented: $confirmingEnd) {
            Button("End", role: .destructive) { model.endNight() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Tonight's drinks will be cleared. Nothing is saved.")
        }
        .sheet(isPresented: $model.showingAddFood) {
            AddFoodView()
        }
    }

    private func content(_ summary: NightSummary) -> some View {
        let color = summary.color.color
        return VStack(alignment: .leading, spacing: 16) {
            header(color)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    countdown(summary, color: color)
                    waveCard(summary, color: color)
                    stats(summary)
                    drinksList(summary)
                }
            }
            .scrollIndicators(.hidden)

            HStack(spacing: 12) {
                Button {
                    model.showingAddFood = true
                } label: {
                    Label("Food", systemImage: "fork.knife")
                }
                .buttonStyle(SecondaryButtonStyle())
                .frame(width: 120)

                Button {
                    model.showingAddDrink = true
                } label: {
                    Label("Add drink", systemImage: "plus")
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 16)
    }

    private func header(_ color: Color) -> some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 10, height: 10)
            SectionLabel(text: "Night Shift")
            if model.state.clock.isFast {
                SpeedBadge(speed: model.state.clock.speed)
            }
            Spacer()
            Button {
                model.showingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Settings")
            Button("End") { confirmingEnd = true }
                .font(.system(size: 17, weight: .semibold))
                .frame(minHeight: 44)
        }
    }

    /// "Just right" first (the most important), then "Next drink", both big and coloured.
    private func countdown(_ summary: NightSummary, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            bigValue(
                icon: summary.justRightTiming.isOverboard ? "exclamationmark.triangle.fill" : "scope",
                label: summary.justRightLabel,
                value: summary.justRightValue,
                color: color,
                extraBold: summary.justRightTiming == .overboard
            )
            bigValue(icon: "clock", label: nextDrinkLabel(summary), value: nextDrinkValue(summary), color: color)
            Text(summary.color.label)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(color)
        }
    }

    private func bigValue(icon: String, label: String, value: String, color: Color, extraBold: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                Text(label)
                    .font(.system(size: 17, weight: .semibold))
            }
            .foregroundStyle(Theme.secondaryText)
            Text(value)
                .font(.system(size: 52, weight: extraBold ? .black : .heavy))
                .foregroundStyle(color)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
        }
    }

    private func nextDrinkLabel(_ summary: NightSummary) -> String {
        guard let minutes = summary.minutesToNextDrink else { return "Next drink" }
        return minutes == 0 ? "Next drink" : "Next drink in"
    }

    private func nextDrinkValue(_ summary: NightSummary) -> String {
        guard let minutes = summary.minutesToNextDrink else { return "Not tonight" }
        return minutes == 0 ? "Now" : Format.minutes(minutes)
    }

    private func waveCard(_ summary: NightSummary, color: Color) -> some View {
        let start = chartStart(summary)
        let end = max(summary.date.addingTimeInterval(2 * 3600), start.addingTimeInterval(4 * 3600))
        let chart = summary.chart(from: start, to: end, points: 121)
        let marks = hourMarks(from: start, to: end)
        return VStack(spacing: 6) {
            WaveChartView(chart: chart, color: color, showLabels: true, lineWidth: 3)
                .frame(height: 150)
            GeometryReader { geo in
                ForEach(marks, id: \.label) { mark in
                    Text(mark.label)
                        .fixedSize()
                        .position(x: min(max(geo.size.width * mark.x, 16), geo.size.width - 16), y: 7)
                }
            }
            .frame(height: 14)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(Theme.secondaryText)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
    }

    private func stats(_ summary: NightSummary) -> some View {
        HStack(spacing: 12) {
            statTile(value: "\(summary.kcal)", unit: "kcal")
            statTile(value: "\(summary.denars)", unit: "ден")
        }
    }

    private func statTile(value: String, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value)
                .font(.system(size: 36, weight: .heavy))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(unit)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }

    private func drinksList(_ summary: NightSummary) -> some View {
        let defaultDrink = model.state.settings.defaultDrink
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                SectionLabel(text: "Tonight")
                Spacer()
                Text("\(Format.count(summary.count)) / \(summary.limit) \(summary.unitName)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)
            }
            .frame(minHeight: 28)

            if model.state.drinks.isEmpty {
                Text("No drinks yet.")
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.vertical, 10)
            }

            ForEach(tonightItems(defaultDrink: defaultDrink)) { item in
                HStack(spacing: 8) {
                    if item.isMeal {
                        Image(systemName: "fork.knife")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.secondaryText)
                            .frame(width: 24)
                    } else {
                        DrinkIconView(icon: item.icon, size: 18)
                            .frame(width: 24)
                    }
                    Text(item.title)
                        .font(.system(size: 16))
                        .foregroundStyle(item.isMeal ? Theme.secondaryText : .white)
                    Spacer()
                    Text(Format.time(item.time))
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.secondaryText)
                }
                .frame(minHeight: 40)
                .overlay(alignment: .top) { Theme.hairline.frame(height: 1) }
                .contentShape(Rectangle())
                .contextMenu {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        if item.isMeal {
                            model.deleteMeal(item.id)
                        } else {
                            model.deleteDrink(item.id)
                        }
                    }
                }
            }

            if !model.state.drinks.isEmpty || !model.state.meals.isEmpty {
                Text("Long-press a drink or meal to delete it.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.top, 6)
            }
        }
    }

    private struct TonightItem: Identifiable {
        let id: UUID
        let title: String
        let time: Date
        let isMeal: Bool
        var icon = ""
    }

    /// Drinks and meals together, newest first.
    private func tonightItems(defaultDrink: DrinkType) -> [TonightItem] {
        let drinks = model.state.drinks.map {
            TonightItem(id: $0.id, title: drinkName($0, defaultDrink: defaultDrink), time: $0.time, isMeal: false,
                        icon: icon(for: $0))
        }
        let meals = model.state.meals.map {
            TonightItem(id: $0.id, title: $0.size.title, time: $0.time, isMeal: true)
        }
        return (drinks + meals).sorted { $0.time > $1.time }
    }

    /// The pixel icon for a logged drink. Drinks logged before the pixel icons existed carry an emoji:
    /// for those, use the catalog drink or my drink type with the same name or id.
    private func icon(for drink: LoggedDrink) -> String {
        if let icon = drink.icon, icon.hasPrefix("img:") { return icon }
        if let match = CatalogDrink.all.first(where: { $0.name == drink.name }) { return match.icon }
        if let type = model.state.settings.drinkType(id: drink.typeID) { return type.displayIcon }
        return DrinkType.guessIcon(drink.name)
    }

    private func drinkName(_ drink: LoggedDrink, defaultDrink: DrinkType) -> String {
        let worth = Double(defaultDrink.limitPerNight) / max(drink.limitPerNight, 0.1) * drink.portion
        guard abs(worth - 1) > 0.001 else { return drink.name }
        return "\(drink.name) (= \(Format.count(worth)) \(worth == 1 ? defaultDrink.name.lowercased() : NightSummary.plural(defaultDrink.name)))"
    }

    /// The chart starts at the full hour before the night (or the first drink) started.
    private func chartStart(_ summary: NightSummary) -> Date {
        let first = ([model.state.nightStartedAt] + model.state.drinks.map(\.time) + model.state.meals.map(\.time))
            .compactMap { $0 }.min() ?? summary.date
        let calendar = Calendar.current
        let hourStart = calendar.dateInterval(of: .hour, for: first)?.start ?? first
        return min(hourStart, summary.date.addingTimeInterval(-3600))
    }

    /// Full hours along the bottom of the chart, as positions from 0 to 1.
    private func hourMarks(from start: Date, to end: Date) -> [(x: Double, label: String)] {
        var marks: [(x: Double, label: String)] = []
        let calendar = Calendar.current
        var t = calendar.dateInterval(of: .hour, for: start)?.start ?? start
        if t < start { t = t.addingTimeInterval(3600) }
        let span = end.timeIntervalSince(start)
        let step: TimeInterval = span > 6 * 3600 ? 2 * 3600 : 3600
        while t <= end {
            marks.append((t.timeIntervalSince(start) / span, Format.time(t)))
            t = t.addingTimeInterval(step)
        }
        return marks
    }
}
