import SwiftUI
import WidgetKit

/// Everything the widget extension offers: the Live Activity and the home-screen widget.
@main
struct AntidrinkWidgetBundle: WidgetBundle {
    var body: some Widget {
        NightLiveActivity()
        NightWidget()
    }
}
