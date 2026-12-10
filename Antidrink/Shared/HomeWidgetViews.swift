import SwiftUI
import WidgetKit

// The home-screen widget's views. In Shared so debug builds of the app can render them.

struct NightEntry: TimelineEntry {
    let date: Date
    let night: NightInfo?
    let hasSharedData: Bool

    struct NightInfo {
        let color: WaveColor
        let label: String
        let nextDrinkAt: Date?
        /// When I will be "just right" (real time), if the wave is still on its way there.
        let justRightAt: Date?
        /// Value when there is no countdown: "Now", "OVERBOARD", "Not yet".
        let justRightValue: String
        /// "Just right in", "Overboard in", "You are"...
        let justRightLabel: String
        let isOverboard: Bool
        let kcal: Int
        let denars: Int
        let countText: String
        let limit: Int
        let unitName: String
        let chart: WaveChart
    }
}

struct NightWidgetView: View {
    let entry: NightEntry

    var body: some View {
        if let night = entry.night {
            nightView(night)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("Antidrink")
                    .font(.system(size: 22, weight: .heavy))
                Spacer()
                Text("No Night Shift")
                    .font(.system(size: 28, weight: .bold))
                Text(entry.hasSharedData
                     ? "Start one in the app. Tonight's numbers show up here."
                     : "This widget cannot read the app's data (no App Group with this signing).")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.secondaryText)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .foregroundStyle(.white)
            .widgetURL(Links.open)
        }
    }

    private func nightView(_ night: NightEntry.NightInfo) -> some View {
        let color = night.color.color
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle().fill(color).frame(width: 10, height: 10)
                Text(night.label.uppercased())
                    .font(.system(size: 13, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(color)
                Spacer()
                Text("\(night.countText) / \(night.limit) \(night.unitName)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)
            }

            // "Just right" first (the most important), then "Next drink", same size and colour.
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Label(night.justRightLabel, systemImage: night.isOverboard ? "exclamationmark.triangle.fill" : "scope")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.secondaryText)
                    Group {
                        if justRightCounting(night), let reach = night.justRightAt {
                            Text(timerInterval: entry.date...reach, countsDown: true)
                                .monospacedDigit()
                        } else {
                            Text(night.justRightValue)
                        }
                    }
                    .font(.system(size: 34, weight: night.isOverboard ? .black : .heavy))
                    .foregroundStyle(color)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 0) {
                    Label(night.nextDrinkAt != nil && !isNow(night) ? "Next drink in" : "Next drink", systemImage: "clock")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.secondaryText)
                    Group {
                        if let next = night.nextDrinkAt, !isNow(night) {
                            Text(timerInterval: entry.date...next, countsDown: true)
                                .monospacedDigit()
                        } else if night.nextDrinkAt == nil {
                            Text("Not tonight")
                        } else {
                            Text("Now")
                        }
                    }
                    .font(.system(size: 34, weight: .heavy))
                    .foregroundStyle(color)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            WaveChartView(chart: night.chart, color: color, showLabels: true)
                .frame(maxHeight: .infinity)

            HStack(alignment: .bottom) {
                HStack(alignment: .firstTextBaseline, spacing: 18) {
                    BigStat(value: night.kcal, unit: "kcal", size: 32)
                    BigStat(value: night.denars, unit: "ден", size: 32)
                }
                Spacer()
                AddDrinkLink()
            }
        }
        .foregroundStyle(.white)
        .widgetURL(Links.open)
    }

    private func justRightCounting(_ night: NightEntry.NightInfo) -> Bool {
        guard let reach = night.justRightAt else { return false }
        return reach > entry.date
    }

    private func isNow(_ night: NightEntry.NightInfo) -> Bool {
        guard let next = night.nextDrinkAt else { return false }
        return next <= entry.date
    }
}
