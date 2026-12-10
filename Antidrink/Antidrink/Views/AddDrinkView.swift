import SwiftUI

/// Screen 3: pick the drink (my quick types, or anything from "All"), the size, how many,
/// and when. Shows what it adds before I confirm.
struct AddDrinkView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    @State private var selectedID: UUID?
    /// A drink picked from "All" (the catalog). Wins over `selectedID` while set.
    @State private var catalogPick: CatalogDrink?
    @State private var catalogType: (type: DrinkType, limitPerNight: Double)?
    @State private var showingCatalog = false
    @State private var quantity = 1
    @State private var minutesAgo = 0
    /// A size from the quick choices. `nil` = the type's normal size.
    @State private var chosenSize: Double?
    /// "Other": any size typed in, in litres.
    @State private var customSizeOn = false
    @State private var customSizeText = ""

    private let whenOptions: [(minutes: Int, label: String)] = [(0, "Now"), (15, "15 min ago"), (30, "30 min ago")]

    private var types: [DrinkType] { model.state.settings.drinkTypes }
    private var selected: DrinkType {
        if catalogPick != nil, let catalogType { return catalogType.type }
        return types.first { $0.id == selectedID } ?? model.state.settings.defaultDrink
    }

    /// Catalog drinks convert into my default drink by their alcohol.
    private var limitOverride: Double? {
        catalogPick == nil ? nil : catalogType?.limitPerNight
    }

    private var customSize: Double? {
        let text = customSizeText.replacingOccurrences(of: ",", with: ".")
        guard let value = Double(text), value > 0, value <= 5 else { return nil }
        return value
    }

    /// The size this drink will be logged with.
    private var size: Double {
        if customSizeOn { return customSize ?? selected.sizeLiters }
        return chosenSize ?? selected.sizeLiters
    }

    private var isNormalSize: Bool { abs(size - selected.sizeLiters) < 0.0005 }

    private var canAdd: Bool { !customSizeOn || customSize != nil }

    /// Common glass and bottle sizes. The quick choices are the type's own size and its neighbours.
    private static let commonSizes: [Double] = [0.02, 0.03, 0.04, 0.05, 0.1, 0.125, 0.15, 0.2, 0.25, 0.33, 0.4, 0.5, 0.75, 1.0, 1.5]

    private var sizeChoices: [Double] {
        let own = selected.sizeLiters
        let smaller = Self.commonSizes.filter { $0 < own - 0.0005 }.suffix(2)
        let larger = Self.commonSizes.filter { $0 > own + 0.0005 }.prefix(2)
        return Array(smaller) + [own] + Array(larger)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    drinkGrid
                    sizePicker
                    quantityRow
                    whenPicker
                    preview
                }
                .padding(16)
            }
            .safeAreaInset(edge: .bottom) {
                Button(confirmTitle) {
                    model.addDrinks(selected, sizeLiters: isNormalSize ? nil : size, limitPerNight: limitOverride, count: quantity, minutesAgo: minutesAgo)
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!canAdd)
                .opacity(canAdd ? 1 : 0.5)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
            .background(Theme.background)
            .navigationTitle("Add drink")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if selectedID == nil { selectedID = model.state.settings.defaultDrinkID }
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-demoCatalog") { showingCatalog = true }
            #endif
        }
        .onChange(of: selectedID) { _, _ in resetSize() }
        .onChange(of: catalogPick) { _, _ in resetSize() }
        .sheet(isPresented: $showingCatalog) {
            CatalogPickerView(myTypes: types) { pick in
                switch pick {
                case .mine(let type):
                    catalogPick = nil
                    selectedID = type.id
                case .catalog(let drink):
                    catalogType = drink.drinkType(defaultDrink: model.state.settings.defaultDrink)
                    catalogPick = drink
                }
                showingCatalog = false
            }
        }
    }

    /// A new drink starts at its own normal size.
    private func resetSize() {
        chosenSize = nil
        customSizeOn = false
        customSizeText = ""
    }

    private var sizePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(text: "Size")
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(sizeChoices, id: \.self) { choice in
                        sizeChip(
                            "\(Format.amount(choice)) L",
                            selected: !customSizeOn && abs((chosenSize ?? selected.sizeLiters) - choice) < 0.0005
                        ) {
                            customSizeOn = false
                            chosenSize = choice
                        }
                    }
                    sizeChip("Other", selected: customSizeOn) {
                        customSizeOn = true
                        if customSizeText.isEmpty { customSizeText = Format.amount(size) }
                    }
                }
            }
            .scrollIndicators(.hidden)

            if customSizeOn {
                HStack {
                    Text("Litres")
                        .font(.system(size: 17, weight: .semibold))
                    Spacer()
                    TextField("0.33", text: $customSizeText)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 20, weight: .bold))
                        .frame(maxWidth: 120)
                    Text("L")
                        .foregroundStyle(Theme.secondaryText)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 52)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                if customSize == nil {
                    Text("Enter a size between 0 and 5 litres.")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.danger)
                }
            }
        }
    }

    private func sizeChip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .padding(.horizontal, 14)
                .frame(minHeight: 40)
                .background(selected ? Color.white : Theme.card, in: Capsule())
                .foregroundStyle(selected ? Theme.background : .white)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// My drink types as quick tiles, plus "All" for everything else.
    private var drinkGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 2), spacing: 10) {
            ForEach(types) { type in
                Button {
                    catalogPick = nil
                    selectedID = type.id
                } label: {
                    drinkTile(
                        icon: type.displayIcon,
                        name: type.name,
                        detail: "\(Format.amount(type.sizeLiters)) L · \(Format.amount(type.abvPercent))%",
                        detail2: "\(type.kcal) kcal · \(type.priceDenars) ден",
                        isSelected: catalogPick == nil && type.id == selected.id
                    )
                }
                .buttonStyle(.plain)
            }

            Button {
                showingCatalog = true
            } label: {
                if let pick = catalogPick {
                    drinkTile(
                        icon: pick.icon,
                        name: pick.name,
                        detail: "\(Format.amount(pick.sizeLiters)) L · \(Format.amount(pick.abvPercent))%",
                        detail2: "Tap to change",
                        isSelected: true
                    )
                } else {
                    drinkTile(icon: "magnifyingglass", name: "All", detail: "Cocktails & more", detail2: "Search all →", isSelected: false, symbol: true)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func drinkTile(icon: String, name: String, detail: String, detail2: String, isSelected: Bool, symbol: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Group {
                if symbol {
                    Image(systemName: icon)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                } else {
                    DrinkIconView(icon: icon, size: 30)
                }
            }
            .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.system(size: 17, weight: .heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(verbatim: detail)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(verbatim: detail2)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(isSelected ? Color.white : .clear, lineWidth: 2)
        }
        .foregroundStyle(.white)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var quantityRow: some View {
        HStack {
            Text("How many")
                .font(.system(size: 17, weight: .semibold))
            Spacer()
            Button {
                quantity = max(1, quantity - 1)
            } label: {
                Text("−").font(.system(size: 22, weight: .bold)).frame(width: 44, height: 44)
                    .background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: 12))
            }
            .accessibilityLabel("One less")
            Text("\(quantity)")
                .font(.system(size: 22, weight: .heavy))
                .frame(width: 32)
            Button {
                quantity = min(9, quantity + 1)
            } label: {
                Text("+").font(.system(size: 22, weight: .bold)).frame(width: 44, height: 44)
                    .background(Theme.cardRaised, in: RoundedRectangle(cornerRadius: 12))
            }
            .accessibilityLabel("One more")
        }
        .foregroundStyle(.white)
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }

    private var whenPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(text: "When")
            Picker("When", selection: $minutesAgo) {
                ForEach(whenOptions, id: \.minutes) { option in
                    Text(option.label).tag(option.minutes)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var preview: some View {
        let now = model.state.now
        var after = model.state
        let time = now.addingTimeInterval(-Double(minutesAgo) * 60)
        let one = LoggedDrink(type: selected, sizeLiters: isNormalSize ? nil : size, limitPerNight: limitOverride, time: time)
        for _ in 0..<quantity {
            after.drinks.append(LoggedDrink(type: selected, sizeLiters: isNormalSize ? nil : size, limitPerNight: limitOverride, time: time))
        }
        let summary = NightSummary(state: after, at: now)

        return VStack(alignment: .leading, spacing: 6) {
            SectionLabel(text: "This adds")
            HStack(alignment: .firstTextBaseline, spacing: 20) {
                addedStat("+\(one.kcal * quantity)", unit: "kcal")
                addedStat("+\(one.priceDenars * quantity)", unit: "ден")
            }
            Text(nextDrinkText(summary))
                .font(.system(size: 15))
                .foregroundStyle(Color.white.opacity(0.85))
            HStack(spacing: 6) {
                Circle().fill(summary.color.color).frame(width: 8, height: 8)
                Text("Colour after this: \(summary.color.label.lowercased())")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(summary.color.color)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }

    private func addedStat(_ value: String, unit: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(value).font(.system(size: 28, weight: .heavy))
            Text(unit).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.secondaryText)
        }
    }

    private func nextDrinkText(_ summary: NightSummary) -> String {
        guard let minutes = summary.minutesToNextDrink else { return "No more drinks tonight after this." }
        if minutes == 0 { return "You could still have another one right after." }
        return "Next drink in about \(Format.minutes(minutes)) after this."
    }

    private var confirmTitle: String {
        let name = quantity == 1 ? selected.name.lowercased() : NightSummary.plural(selected.name)
        return isNormalSize ? "Add \(quantity) \(name)" : "Add \(quantity) \(name) · \(Format.amount(size)) L"
    }
}
