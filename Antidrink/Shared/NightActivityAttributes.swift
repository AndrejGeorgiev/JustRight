import ActivityKit
import Foundation

/// The data behind the Live Activity.
///
/// The app sends a new `ContentState` every time something changes. iOS does not run
/// our code to redraw the Live Activity; it only shows the latest state it got.
/// The countdown is the exception: it is a system timer and ticks on its own.
struct NightActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var color: WaveColor
        /// When the next drink is fine, in real time (the system timer counts towards it).
        /// `nil` = not tonight.
        var nextDrinkAt: Date?
        /// When I get "just right" (real time inside `.at`).
        var justRight: JustRightTiming
        /// The update is marked stale at the first countdown that runs out (just right or
        /// next drink). iOS then redraws it once by itself, even if the app does not run:
        /// with this colour, and with every countdown that ended by then shown as reached.
        var staleAt: Date?
        var colorWhenStale: WaveColor
        /// Real time of this update.
        var updatedAt: Date
        var kcal: Int
        var denars: Int
        var countText: String
        var limit: Int
        var unitName: String
        var chart: WaveChart
        /// 1 normally. Shown as a "×10" badge while testing with a faster clock.
        var speed: Double
    }

    var startedAt: Date
}

extension NightActivityAttributes.ContentState {
    init(summary: NightSummary, staleAt: Date?, colorWhenStale: WaveColor, clock: TestClock) {
        let justRight: JustRightTiming
        if case .at(let reach) = summary.justRightTiming {
            justRight = .at(clock.realDate(for: reach))
        } else {
            justRight = summary.justRightTiming
        }
        self.init(
            color: summary.color,
            nextDrinkAt: summary.nextDrinkAt.map(clock.realDate(for:)),
            justRight: justRight,
            staleAt: staleAt.map(clock.realDate(for:)),
            colorWhenStale: colorWhenStale,
            updatedAt: clock.realDate(for: summary.date),
            kcal: summary.kcal,
            denars: summary.denars,
            countText: Format.count(summary.count),
            limit: summary.limit,
            unitName: summary.unitName,
            chart: summary.lockScreenChart(),
            speed: clock.speed
        )
    }
}
