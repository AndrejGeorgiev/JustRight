import SwiftUI

/// The quotes, one list per category: the day reminders, and the check-ins in each colour.
/// Add, edit and delete them.
struct QuotesView: View {
    @EnvironmentObject private var model: AppModel
    @State private var category: QuoteCategory = .day
    @State private var newQuote = ""

    private var quotes: [String] { model.state.settings.quotes[category] }

    var body: some View {
        List {
            Section {
                Picker("Category", selection: $category) {
                    ForEach(QuoteCategory.allCases) { category in
                        Text(category.title).tag(category)
                    }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } footer: {
                Text(category.explanation)
            }

            Section {
                HStack {
                    TextField("New \(category.title.lowercased()) quote", text: $newQuote, axis: .vertical)
                        .submitLabel(.done)
                        .onSubmit(add)
                    Button("Add", action: add)
                        .disabled(newQuote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }

            Section {
                ForEach(Array(quotes.enumerated()), id: \.offset) { index, quote in
                    TextField("Quote", text: Binding(
                        get: { quote },
                        set: { text in
                            let current = category
                            model.updateSettings { settings in
                                if settings.quotes[current].indices.contains(index) {
                                    settings.quotes[current][index] = text
                                }
                            }
                        }
                    ), axis: .vertical)
                }
                .onDelete { offsets in
                    let current = category
                    model.updateSettings { $0.quotes[current].remove(atOffsets: offsets) }
                }
            } footer: {
                Text(quotes.isEmpty
                     ? "No quotes here yet. Notifications in this category come without a quote."
                     : "Tap a quote to edit it. Swipe left to delete. They are used in a shuffled order.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Quotes")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: category) { _, _ in newQuote = "" }
    }

    private func add() {
        let text = newQuote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let current = category
        model.updateSettings { $0.quotes[current].insert(text, at: 0) }
        newQuote = ""
    }
}
