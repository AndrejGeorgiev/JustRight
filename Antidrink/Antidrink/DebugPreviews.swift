#if DEBUG
import SwiftUI

/// Debug only: draws the lock-screen card for a green, a yellow and a red night into PNG files
/// in Documents/Previews, so the layout can be checked from the command line.
/// Start the app with `-renderPreviews` to use it.
@MainActor
enum DebugPreviews {
    static func renderIfAsked() {
        guard ProcessInfo.processInfo.arguments.contains("-renderPreviews") else { return }
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Previews", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let now = Date()
        let nights: [(String, [Double])] = [
            ("blue", [-40]),
            ("green", [-5, -4, -3, -2]),
            ("yellow", [-6, -5, -4, -3, -2]),
            ("red", [-50, -49, -48, -47, -46]),
        ]
        for (name, minutes) in nights {
            var state = AppState.initial
            state.phase = .night
            state.drinks = minutes.map { LoggedDrink(type: state.settings.defaultDrink, time: now.addingTimeInterval($0 * 60)) }
            if name == "blue" {
                state.meals = [LoggedMeal(size: .normal, time: now.addingTimeInterval(-50 * 60))]
            }
            let summary = NightSummary(state: state, at: now)
            let content = NightActivityAttributes.ContentState(summary: summary, staleAt: nil, colorWhenStale: summary.color, clock: TestClock())
            let card = LockScreenCard(state: content, isStale: false)
                .frame(width: 361, height: 160)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 24))
                .padding(16)
                .background(Theme.background)
                .environment(\.colorScheme, .dark)
            let renderer = ImageRenderer(content: card)
            renderer.scale = 3
            if let data = renderer.uiImage?.pngData() {
                try? data.write(to: folder.appendingPathComponent("lockscreen-\(name).png"))
            }

            // The large home-screen widget (about 364 × 382 points on a 6.3" iPhone).
            let entry = NightEntry(date: now, night: .init(
                color: summary.color, label: summary.color.label, nextDrinkAt: summary.nextDrinkAt,
                justRightAt: summary.justRightDate, justRightValue: summary.justRightValue,
                justRightLabel: summary.justRightLabel, isOverboard: summary.justRightTiming.isOverboard,
                kcal: summary.kcal, denars: summary.denars, countText: Format.count(summary.count),
                limit: summary.limit, unitName: summary.unitName,
                chart: summary.chart(from: now.addingTimeInterval(-3600), to: now.addingTimeInterval(2 * 3600), points: 61)
            ), hasSharedData: true)
            let widget = NightWidgetView(entry: entry)
                .padding(16)
                .frame(width: 364, height: 382)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 24))
                .padding(16)
                .background(Theme.background)
                .environment(\.colorScheme, .dark)
            let widgetRenderer = ImageRenderer(content: widget)
            widgetRenderer.scale = 3
            if let data = widgetRenderer.uiImage?.pngData() {
                try? data.write(to: folder.appendingPathComponent("widget-\(name).png"))
            }
        }
    }
}
#endif
