import SwiftUI

/// Shows Home or the Night Shift, and handles the "Add drink" link from the Live Activity.
struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if model.state.phase == .night {
                NightView()
            } else {
                HomeView()
            }
        }
        .preferredColorScheme(.dark)
        .tint(Theme.link)
        .sheet(isPresented: $model.showingAddDrink) {
            AddDrinkView()
        }
        .sheet(isPresented: $model.showingSettings) {
            SettingsView()
        }
        .fullScreenCover(item: $model.shownPhoto) { photo in
            PhotoViewer(name: photo.name)
        }
        .onOpenURL { url in
            // antidrink://add comes from the "Add drink" button on the Live Activity and the widget.
            if url.host == "add", model.state.phase == .night {
                model.showingSettings = false
                model.showingAddDrink = true
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.becameActive()
            }
        }
        .task {
            // On launch: restart the Live Activity if the night is still on
            // (for example after iOS ended it at 8 hours) and plan the notifications.
            model.becameActive()
            #if DEBUG
            DebugPreviews.renderIfAsked()
            #endif
        }
    }
}

/// Small reusable pieces for the screens.
struct SectionLabel: View {
    var text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 13, weight: .bold))
            .tracking(0.6)
            .foregroundStyle(Theme.secondaryText)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .bold))
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Color.white.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 16))
            .foregroundStyle(Theme.background)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Theme.card.opacity(configuration.isPressed ? 0.7 : 1), in: RoundedRectangle(cornerRadius: 16))
            .foregroundStyle(.white)
    }
}
