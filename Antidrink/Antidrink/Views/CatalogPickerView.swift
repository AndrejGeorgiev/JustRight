import SwiftUI

/// "All": every drink, searchable by name. My own drink types first, then the catalog
/// (cocktails, beer, wine, spirits). Picking one goes back to Add drink with it selected.
struct CatalogPickerView: View {
    enum Pick {
        case mine(DrinkType)
        case catalog(CatalogDrink)
    }

    let myTypes: [DrinkType]
    let onPick: (Pick) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    private var query: String {
        search.trimmingCharacters(in: .whitespaces).lowercased()
    }

    private func matches(_ name: String) -> Bool {
        query.isEmpty || name.lowercased().contains(query)
    }

    private var myMatches: [DrinkType] { myTypes.filter { matches($0.name) } }

    private func catalogMatches(_ category: CatalogDrink.Category) -> [CatalogDrink] {
        CatalogDrink.all.filter { $0.category == category && matches($0.name) }
    }

    private var nothingFound: Bool {
        myMatches.isEmpty && CatalogDrink.Category.allCases.allSatisfy { catalogMatches($0).isEmpty }
    }

    var body: some View {
        NavigationStack {
            List {
                if !myMatches.isEmpty {
                    Section("My drinks") {
                        ForEach(myMatches) { type in
                            row(
                                icon: type.displayIcon,
                                name: type.name,
                                detail: detail(size: type.sizeLiters, abv: type.abvPercent, kcal: type.kcal, price: type.priceDenars)
                            ) {
                                onPick(.mine(type))
                            }
                        }
                    }
                }

                ForEach(CatalogDrink.Category.allCases) { category in
                    let drinks = catalogMatches(category)
                    if !drinks.isEmpty {
                        Section(category.rawValue) {
                            ForEach(drinks) { drink in
                                row(
                                    icon: drink.icon,
                                    name: drink.name,
                                    detail: detail(size: drink.sizeLiters, abv: drink.abvPercent, kcal: drink.kcal, price: drink.priceDenars)
                                ) {
                                    onPick(.catalog(drink))
                                }
                            }
                        }
                    }
                }

                if nothingFound {
                    Section {
                        Text("Nothing called \"\(search)\". Add it as your own drink type in Settings, or pick something close and change the size.")
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search drinks")
            .navigationTitle("All drinks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func row(icon: String, name: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                DrinkIconView(icon: icon, size: 26)
                    .frame(width: 44, height: 44)
                    .background(Theme.cardRaised, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(verbatim: detail)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func detail(size: Double, abv: Double, kcal: Int, price: Int) -> String {
        "\(Format.amount(size)) L · \(Format.amount(abv))% · \(kcal) kcal · \(price) ден"
    }
}
