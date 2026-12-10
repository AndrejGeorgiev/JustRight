import ActivityKit
import SwiftUI
import WidgetKit

/// The Live Activity: design B on the lock screen, plus the Dynamic Island.
struct NightLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NightActivityAttributes.self) { context in
            LockScreenCard(state: context.state, isStale: context.isStale)
                .activityBackgroundTint(Theme.card)
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let state = context.state
            let color = state.displayColor(isStale: context.isStale)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.justRightCaption(isStale: context.isStale))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.secondaryText)
                        JustRightValue(state: state, isStale: context.isStale)
                            .font(.system(size: 20, weight: .heavy))
                            .foregroundStyle(color)
                    }
                    .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Next drink")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.secondaryText)
                        NextDrinkValue(state: state, isStale: context.isStale)
                            .font(.system(size: 20, weight: .heavy))
                            .foregroundStyle(color)
                    }
                    .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 8) {
                        WaveChartView(chart: state.chart, color: color, lineWidth: 2)
                            .frame(height: 36)
                        HStack(alignment: .firstTextBaseline) {
                            BigStat(value: state.kcal, unit: "kcal", size: 22)
                            BigStat(value: state.denars, unit: "ден", size: 22)
                            Spacer()
                            AddDrinkLink()
                        }
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                // While the wave is still on its way to "just right", the island counts down
                // to it (target icon). Otherwise it counts down to the next drink (clock icon).
                HStack(spacing: 4) {
                    Circle().fill(color).frame(width: 9, height: 9)
                    Image(systemName: islandIcon(state, isStale: context.isStale))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(color)
                }
                .padding(.leading, 2)
            } compactTrailing: {
                Group {
                    if islandShowsJustRight(state, isStale: context.isStale) {
                        JustRightValue(state: state, isStale: context.isStale)
                    } else {
                        NextDrinkValue(state: state, isStale: context.isStale, short: true)
                    }
                }
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(color)
                .frame(maxWidth: 48)
            } minimal: {
                Image(systemName: "scope")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(color)
            }
            .keylineTint(color)
        }
    }
}

/// The compact island shows the just-right (or overboard) countdown while it runs,
/// "OVER" while overboard, and otherwise the next drink.
private func islandShowsJustRight(_ state: NightActivityAttributes.ContentState, isStale: Bool) -> Bool {
    switch state.justRightShown(isStale: isStale) {
    case .at, .overboardAt, .overboard: return true
    default: return false
    }
}

private func islandIcon(_ state: NightActivityAttributes.ContentState, isStale: Bool) -> String {
    switch state.justRightShown(isStale: isStale) {
    case .overboardAt, .overboard: return "exclamationmark.triangle.fill"
    case .at: return "scope"
    default: return "clock"
    }
}
