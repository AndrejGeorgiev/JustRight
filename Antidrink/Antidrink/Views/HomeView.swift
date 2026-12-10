import SwiftUI

/// Screen 1: start the day ("Today I will drink") or the Night Shift.
/// While the Day Phase is on, it shows that instead.
struct HomeView: View {
    @EnvironmentObject private var model: AppModel

    private var settings: Settings { model.state.settings }
    private var plan: String {
        "\(settings.justRightCount) \(NightSummary.plural(settings.defaultDrink.name)) in \(Format.count(settings.justRightHours)) hours"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                Button {
                    model.showingSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Theme.card, in: Circle())
                }
                .accessibilityLabel("Settings")
            }

            Text("Antidrink")
                .font(.system(size: 34, weight: .heavy))
                .padding(.top, 8)

            Spacer()

            if model.state.phase == .day {
                dayCard
                VStack(spacing: 12) {
                    Button("Start Night Shift") { model.startNight() }
                        .buttonStyle(PrimaryButtonStyle())
                    Button("Not drinking today") { model.stopDay() }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.link)
                        .frame(minHeight: 44)
                }
                .padding(.top, 32)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Going out\ntonight?")
                        .font(.system(size: 28, weight: .bold))
                    Text("Start in the morning and I'll remind you during the day. Your perfect night: \(plan).")
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.secondaryText)
                        .lineSpacing(3)
                }
                VStack(spacing: 12) {
                    Button("Today I will drink") { model.startDay() }
                        .buttonStyle(PrimaryButtonStyle())
                    Button("Start Night Shift now") { model.startNight() }
                        .buttonStyle(SecondaryButtonStyle())
                }
                .padding(.top, 32)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 16)
    }

    private var dayCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle().fill(WaveColor.yellow.color).frame(width: 10, height: 10)
                SectionLabel(text: "Day Phase is on")
            }
            if let next = model.nextDayReminder {
                Text("Next reminder at \(Format.time(next))")
                    .font(.system(size: 22, weight: .bold))
            } else {
                Text("No more reminders today")
                    .font(.system(size: 22, weight: .bold))
            }
            Text("Tonight: \(plan) is just right.")
                .font(.system(size: 15))
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }
}
