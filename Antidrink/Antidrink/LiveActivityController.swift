import ActivityKit
import Foundation

/// Starts, updates and ends the Live Activity on the lock screen.
@MainActor
final class LiveActivityController {
    private var activities: [Activity<NightActivityAttributes>] {
        Activity<NightActivityAttributes>.activities
    }

    /// Brings the Live Activity in line with the app state.
    /// - Parameter canStart: Only true while the app is on screen. iOS does not let an app
    ///   start a Live Activity from the background (for example from a notification button).
    func sync(_ state: AppState, canStart: Bool) async {
        guard state.phase == .night else {
            await endAll()
            return
        }

        let clock = state.clock
        let now = clock.now()
        let summary = NightSummary(state: state, at: now)
        // The first countdown that runs out. Marking the update stale then makes iOS redraw
        // it once more without the app running, so it can show "now" instead of 0:00.
        let upcoming = [summary.nextDrinkAt, summary.justRightDate].compactMap { $0 }.filter { $0 > now }
        let staleAt = upcoming.min()
        let colorWhenStale = staleAt.map { NightSummary(state: state, at: $0).color } ?? summary.color
        let contentState = NightActivityAttributes.ContentState(
            summary: summary, staleAt: staleAt, colorWhenStale: colorWhenStale, clock: clock
        )
        // iOS needs real time here.
        let content = ActivityContent(state: contentState, staleDate: staleAt.map(clock.realDate(for:)))

        let alive = activities.filter { $0.activityState == .active || $0.activityState == .stale }
        if alive.isEmpty {
            guard canStart, ActivityAuthorizationInfo().areActivitiesEnabled else { return }
            // Clean up ones iOS already ended (for example after 8 hours).
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            do {
                _ = try Activity.request(
                    attributes: NightActivityAttributes(startedAt: state.nightStartedAt ?? now),
                    content: content,
                    pushType: nil
                )
            } catch {
                print("Antidrink: could not start Live Activity: \(error)")
            }
        } else {
            for activity in alive {
                await activity.update(content)
            }
        }
    }

    func endAll() async {
        for activity in activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    var areEnabled: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }
}
