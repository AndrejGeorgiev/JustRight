import SwiftUI
import UIKit

/// One photo full screen with its quote, opened from a photo reminder. Tap anywhere to close.
struct PhotoViewer: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let name: String

    private var url: URL { PhotoLibrary.folder.appendingPathComponent(name) }

    private var quote: String {
        NotificationScheduler.quote(for: url, settings: model.state.settings)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 20) {
                Spacer(minLength: 0)
                if let image = UIImage(contentsOfFile: url.path) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                } else {
                    Text("This photo is no longer in the app.")
                        .foregroundStyle(Theme.secondaryText)
                }
                Text(quote)
                    .font(.system(size: 24, weight: .heavy))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                Spacer(minLength: 0)
                Text("Tap anywhere to close")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondaryText)
            }
            .padding(20)
        }
        .contentShape(Rectangle())
        .onTapGesture { dismiss() }
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Photo: \(quote). Close")
    }
}
