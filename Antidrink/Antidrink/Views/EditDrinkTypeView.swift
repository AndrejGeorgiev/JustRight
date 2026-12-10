import SwiftUI

/// Screen 5: edit one drink type. Changes are saved with "Save".
struct EditDrinkTypeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    let original: DrinkType
    let isNew: Bool

    @State private var draft: DrinkType
    @State private var isDefault: Bool
    @State private var confirmingDelete = false

    init(original: DrinkType, isNew: Bool) {
        self.original = original
        self.isNew = isNew
        _draft = State(initialValue: original)
        _isDefault = State(initialValue: false)
    }

    private var defaultDrink: DrinkType { model.state.settings.defaultDrink }

    private var isValid: Bool {
        !draft.name.trimmingCharacters(in: .whitespaces).isEmpty
            && draft.sizeLiters > 0 && draft.abvPercent >= 0 && draft.abvPercent <= 100
            && draft.kcal >= 0 && draft.priceDenars >= 0 && draft.limitPerNight >= 1
    }

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $draft.name)
                HStack {
                    Text("Icon")
                    Spacer()
                    DrinkIconView(icon: draft.displayIcon, size: 22)
                    // One emoji. Empty = a pixel icon picked from the name.
                    TextField("Auto", text: Binding(
                        get: { draft.icon ?? "" },
                        set: { text in
                            let first = text.trimmingCharacters(in: .whitespaces).last.map(String.init)
                            draft.icon = first
                        }
                    ))
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 24))
                    .frame(maxWidth: 60)
                }
                numberRow("Size", value: $draft.sizeLiters, unit: "L", decimal: true)
                numberRow("Alcohol", value: $draft.abvPercent, unit: "%", decimal: true)
                intRow("Calories", value: $draft.kcal, unit: "kcal")
                intRow("Price", value: $draft.priceDenars, unit: "ден")
                intRow("Limit per night", value: $draft.limitPerNight, unit: "")
            } footer: {
                Text(conversionText)
            }

            Section {
                Toggle("Default drink", isOn: $isDefault)
            } footer: {
                Text("The default drink is what the check-in adds with \"+1\", and what everything is counted in.")
            }

            if !isNew {
                Section {
                    Button("Delete drink type", role: .destructive) { confirmingDelete = true }
                        .disabled(model.state.settings.drinkTypes.count <= 1)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(isNew ? "New drink type" : (draft.name.isEmpty ? "Drink type" : draft.name))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", action: save).disabled(!isValid)
            }
        }
        .confirmationDialog("Delete \(original.name)?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: delete)
        } message: {
            Text("Drinks you already logged tonight stay as they are.")
        }
        .onAppear {
            isDefault = !isNew && model.state.settings.defaultDrinkID == original.id
        }
    }

    private var conversionText: String {
        guard draft.limitPerNight >= 1, !draft.name.isEmpty else {
            return "The limit says how drinks convert into each other."
        }
        if isDefault || draft.id == defaultDrink.id {
            return "Limit \(draft.limitPerNight): this is your reference number for one night."
        }
        let worth = Double(defaultDrink.limitPerNight) / Double(draft.limitPerNight)
        return "The limit says how drinks convert. \(defaultDrink.limitPerNight) \(NightSummary.plural(defaultDrink.name)) = \(draft.limitPerNight) \(NightSummary.plural(draft.name)), so 1 \(draft.name.lowercased()) counts as \(Format.count(worth)) \(worth == 1 ? defaultDrink.name.lowercased() : NightSummary.plural(defaultDrink.name))."
    }

    private func numberRow(_ label: String, value: Binding<Double>, unit: String, decimal: Bool) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField(label, value: value, format: .number.precision(.fractionLength(0...2)))
                .keyboardType(decimal ? .decimalPad : .numberPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 110)
            Text(unit)
                .foregroundStyle(Theme.secondaryText)
                .frame(width: 36, alignment: .leading)
        }
    }

    private func intRow(_ label: String, value: Binding<Int>, unit: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField(label, value: value, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 110)
            Text(unit)
                .foregroundStyle(Theme.secondaryText)
                .frame(width: 36, alignment: .leading)
        }
    }

    private func save() {
        var saved = draft
        saved.name = saved.name.trimmingCharacters(in: .whitespaces)
        model.updateSettings { settings in
            if let index = settings.drinkTypes.firstIndex(where: { $0.id == saved.id }) {
                settings.drinkTypes[index] = saved
            } else {
                settings.drinkTypes.append(saved)
            }
            if isDefault {
                settings.defaultDrinkID = saved.id
            }
        }
        dismiss()
    }

    private func delete() {
        model.updateSettings { settings in
            settings.drinkTypes.removeAll { $0.id == original.id }
        }
        dismiss()
    }
}
