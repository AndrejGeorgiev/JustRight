import ActivityKit
import SwiftUI

// The Live Activity's views. They live in Shared so the app can draw them too
// (debug builds render them to images to check the layout without a phone).

enum Links {
    /// Opens the app on the "Add drink" screen.
    static let addDrink = URL(string: "antidrink://add")!
    static let open = URL(string: "antidrink://open")!
}

extension NightActivityAttributes.ContentState {
    func displayColor(isStale: Bool) -> Color {
        (isStale ? colorWhenStale : color).color
    }

    /// True when a moment (real time) has passed at the time this is drawn: it was already
    /// past at the update, or the update went stale at or after it.
    func hasPassed(_ date: Date, isStale: Bool) -> Bool {
        if date <= updatedAt { return true }
        guard isStale, let staleAt else { return false }
        return date <= staleAt
    }

    /// True when the next drink is fine right now (or the countdown has run out).
    func nextDrinkIsNow(isStale: Bool) -> Bool {
        guard let next = nextDrinkAt else { return false }
        return hasPassed(next, isStale: isStale)
    }

    /// "Just right" as it should show now: a countdown that ran out counts as reached.
    func justRightShown(isStale: Bool) -> JustRightTiming {
        switch justRight {
        case .at(let reach) where hasPassed(reach, isStale: isStale): return .now
        case .overboardAt(let over) where hasPassed(over, isStale: isStale): return .overboard
        default: return justRight
        }
    }

    /// The small caption for the just-right value: "Just right in", "Overboard in", "You are"...
    func justRightCaption(isStale: Bool) -> String {
        switch justRightShown(isStale: isStale) {
        case .at: "Just right in"
        case .now, .notReached: "Just right"
        case .overboardAt: "Overboard in"
        case .overboard: "You are"
        }
    }
}

/// Design B, lock screen. iOS allows at most about 160 points of height here.
/// "Just right" comes first: it is the most important line.
struct LockScreenCard: View {
    let state: NightActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        let color = state.displayColor(isStale: isStale)
        // Height budget (160 points): two short text lines, a tall graph, the stats row.
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 8, height: 8)
                JustRightLine(state: state, isStale: isStale)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if state.speed != 1 {
                    SpeedBadge(speed: state.speed)
                }
                Text("\(state.countText) / \(state.limit) \(state.unitName)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)
                    .lineLimit(1)
            }
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(color)
            .frame(height: 18)

            HStack(spacing: 6) {
                Image(systemName: "clock")
                    .font(.system(size: 9, weight: .bold))
                    .frame(width: 8)
                NextDrinkLine(state: state, isStale: isStale)
                    .lineLimit(1)
                Spacer(minLength: 4)
            }
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(color)
            .frame(height: 18)

            // Narrow and tall enough to read as a graph, not a stretched line.
            WaveChartView(chart: state.chart, color: color)
                .frame(height: 56)
                .padding(.horizontal, 64)

            HStack(alignment: .center) {
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    BigStat(value: state.kcal, unit: "kcal", size: 22)
                    BigStat(value: state.denars, unit: "ден", size: 22)
                }
                Spacer(minLength: 8)
                AddDrinkLink(compact: true)
            }
            .frame(height: 36)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .foregroundStyle(.white)
    }
}

/// "Just right in 19:42" with a live system timer, "Just right now", "Above just right"...
struct JustRightLine: View {
    let state: NightActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        switch state.justRightShown(isStale: isStale) {
        case .at(let reach):
            Text("Just right in \(Text(timerInterval: state.updatedAt...reach, countsDown: true))")
        case .now:
            Text("Just right now")
        case .overboardAt(let over):
            Text("\(Image(systemName: "exclamationmark.triangle.fill")) Overboard in \(Text(timerInterval: state.updatedAt...over, countsDown: true))")
                .fontWeight(.heavy)
        case .overboard:
            Text("\(Image(systemName: "exclamationmark.triangle.fill")) OVERBOARD")
                .fontWeight(.black)
        case .notReached:
            Text("Just right: not yet")
        }
    }
}

/// Just the value: "19:42", "Now", "Above", "Not yet".
struct JustRightValue: View {
    let state: NightActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        switch state.justRightShown(isStale: isStale) {
        case .at(let reach), .overboardAt(let reach):
            Text(timerInterval: state.updatedAt...reach, countsDown: true)
                .monospacedDigit()
        case .now:
            Text("Now")
        case .overboard:
            Text("OVER")
                .fontWeight(.black)
        case .notReached:
            Text("Not yet")
        }
    }
}

/// "Next drink in 24:59" with a live system timer, "Next drink: now", or "No more tonight".
struct NextDrinkLine: View {
    let state: NightActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        if state.nextDrinkAt == nil {
            Text("No more drinks tonight")
        } else if state.nextDrinkIsNow(isStale: isStale) {
            Text("Next drink: now")
        } else if let next = state.nextDrinkAt {
            Text("Next drink in \(Text(timerInterval: state.updatedAt...next, countsDown: true))")
        }
    }
}

/// Just the value: "24:59", "now" or "—".
struct NextDrinkValue: View {
    let state: NightActivityAttributes.ContentState
    let isStale: Bool
    var short = false

    var body: some View {
        if state.nextDrinkAt == nil {
            Text("—")
        } else if state.nextDrinkIsNow(isStale: isStale) {
            Text(short ? "now" : "Now")
        } else if let next = state.nextDrinkAt {
            Text(timerInterval: state.updatedAt...next, countsDown: true)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
    }
}

struct BigStat: View {
    let value: Int
    let unit: String
    var size: CGFloat

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            // verbatim: no thousands separator, "1.075" would read like 1 kcal.
            Text(verbatim: String(value))
                .font(.system(size: size, weight: .heavy))
                .minimumScaleFactor(0.7)
            Text(unit)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.secondaryText)
        }
        .lineLimit(1)
    }
}

/// "×10": shown while the test clock runs faster than real time.
struct SpeedBadge: View {
    let speed: Double

    var body: some View {
        Text(verbatim: "×\(Format.count(speed))")
            .font(.system(size: 12, weight: .heavy))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color(hex: 0x8AB4FF), in: Capsule())
            .foregroundStyle(Theme.background)
    }
}

struct AddDrinkLink: View {
    /// Smaller, for the lock-screen card where height is tight.
    var compact = false

    var body: some View {
        Link(destination: Links.addDrink) {
            Label("Add drink", systemImage: "plus")
                .font(.system(size: compact ? 14 : 15, weight: .bold))
                .padding(.horizontal, compact ? 12 : 14)
                .frame(height: compact ? 36 : 44)
                .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: compact ? 12 : 14))
                .foregroundStyle(.white)
        }
    }
}
