import PhotosUI
import SwiftUI

/// My photos for the photo reminders. Each photo has its own quote, written right under it.
/// Add more from the photo library, delete with the × button.
struct PhotosView: View {
    @EnvironmentObject private var photos: PhotoLibrary
    @EnvironmentObject private var model: AppModel
    @State private var picked: [PhotosPickerItem] = []
    @State private var toDelete: URL?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PhotosPicker(selection: $picked, maxSelectionCount: 20, matching: .images) {
                    Label("Add from Photos", systemImage: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                }

                if photos.photos.isEmpty {
                    Text("No photos yet. Photo reminders are off until you add one.")
                        .foregroundStyle(Theme.secondaryText)
                }

                ForEach(photos.photos, id: \.self) { url in
                    photoRow(url)
                }

                Text("A photo reminder shows one photo with its quote. Without a quote it says \"Hey, remember this.\"")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background)
        .navigationTitle("Photos")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: picked) { _, items in
            guard !items.isEmpty else { return }
            Task {
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        photos.add(imageData: data)
                    }
                }
                picked = []
                await model.sync()
            }
        }
        .confirmationDialog("Delete this photo?", isPresented: Binding(
            get: { toDelete != nil },
            set: { if !$0 { toDelete = nil } }
        ), titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let url = toDelete {
                    let name = url.lastPathComponent
                    photos.delete(url)
                    model.updateSettings { $0.photoQuotes[name] = nil }
                }
                toDelete = nil
            }
        }
    }

    private func photoRow(_ url: URL) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Thumbnail(url: url)
                .frame(width: 96, height: 96)
                .overlay(alignment: .topTrailing) {
                    Button {
                        toDelete = url
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 22))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .black.opacity(0.6))
                            .frame(width: 44, height: 44)
                    }
                    .offset(x: 12, y: -12)
                    .accessibilityLabel("Delete photo")
                }

            VStack(alignment: .leading, spacing: 6) {
                Text("Quote for this photo")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)
                TextField("Hey, remember this.", text: Binding(
                    get: { model.state.settings.photoQuotes[url.lastPathComponent] ?? "" },
                    set: { text in
                        let name = url.lastPathComponent
                        model.updateSettings { $0.photoQuotes[name] = text }
                    }
                ), axis: .vertical)
                .font(.system(size: 16))
                .lineLimit(2...5)
                .padding(10)
                .background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct Thumbnail: View {
    let url: URL

    var body: some View {
        Color.clear
            .overlay {
                if let image = UIImage(contentsOfFile: url.path) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Theme.cardRaised
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
