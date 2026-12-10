import SwiftUI
import WidgetKit

/// The large home-screen widget. Same info as the Live Activity.
///
/// Unlike the Live Activity, a widget can plan ahead: it gets a list of entries for the
/// next hours, each with the colour and wave for that moment. So the colour goes down
/// by itself as the wave goes down, without the app running.
/// It reads the app's data through the App Group. Without it, it shows a hint instead.
struct NightWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NightWidget", provider: NightProvider()) { entry in
            NightWidgetView(entry: entry)
                .containerBackground(Theme.card, for: .widget)
        }
        .configurationDisplayName("Night Shift")
        .description("Next drink, calories, money and the wave.")
        .supportedFamilies([.systemLarge])
    }
}

struct NightProvider: TimelineProvider {
    func placeholder(in context: Context) -> NightEntry {
        NightEntry(date: .now, night: sample(), hasSharedData: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (NightEntry) -> Void) {
        let state = Store.load()
        if state.phase == .night {
            completion(entry(for: state, at: .now))
        } else {
            completion(NightEntry(date: .now, night: context.isPreview ? sample() : nil, hasSharedData: Store.isShared))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NightEntry>) -> Void) {
        let state = Store.load()
        guard state.phase == .night else {
            completion(Timeline(entries: [NightEntry(date: .now, night: nil, hasSharedData: Store.isShared)], policy: .never))
            return
        }
        // One entry every 5 minutes (app time) for the next 3 hours. With a fast test clock
        // the entries come closer together in real time. The app asks for a new timeline
        // whenever I add a drink.
        let now = Date()
        let step = max(state.clock.realSeconds(5 * 60), 60)
        let count = min(Int(state.clock.realSeconds(3 * 3600) / step) + 1, 60)
        let entries = (0..<count).map { i in
            entry(for: state, at: now.addingTimeInterval(Double(i) * step))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    /// `date` is real time (when the entry shows). The numbers are for the app time at that moment.
    private func entry(for state: AppState, at date: Date) -> NightEntry {
        let appTime = state.clock.now(date)
        let summary = NightSummary(state: state, at: appTime)
        return NightEntry(
            date: date,
            night: .init(
                color: summary.color,
                label: summary.color.label,
                nextDrinkAt: summary.nextDrinkAt.map(state.clock.realDate(for:)),
                justRightAt: summary.justRightDate.map(state.clock.realDate(for:)),
                justRightValue: summary.justRightValue,
                justRightLabel: summary.justRightLabel,
                isOverboard: summary.justRightTiming.isOverboard,
                kcal: summary.kcal,
                denars: summary.denars,
                countText: Format.count(summary.count),
                limit: summary.limit,
                unitName: summary.unitName,
                chart: summary.chart(from: appTime.addingTimeInterval(-3600), to: appTime.addingTimeInterval(2 * 3600), points: 61)
            ),
            hasSharedData: true
        )
    }

    private func sample() -> NightEntry.NightInfo {
        var state = AppState.initial
        let now = Date()
        state.phase = .night
        state.drinks = [80, 45, 10].map { LoggedDrink(type: state.settings.defaultDrink, time: now.addingTimeInterval(-Double($0) * 60)) }
        let summary = NightSummary(state: state, at: now)
        return .init(
            color: summary.color, label: summary.color.label, nextDrinkAt: summary.nextDrinkAt,
            justRightAt: summary.justRightDate, justRightValue: summary.justRightValue,
            justRightLabel: summary.justRightLabel, isOverboard: summary.justRightTiming.isOverboard,
            kcal: summary.kcal, denars: summary.denars, countText: Format.count(summary.count),
            limit: summary.limit, unitName: summary.unitName,
            chart: summary.chart(from: now.addingTimeInterval(-3600), to: now.addingTimeInterval(2 * 3600), points: 61)
        )
    }
}
