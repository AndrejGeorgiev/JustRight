import Foundation

/// Every drink I can pick from "All" when adding a drink: cocktails, beers, wines and spirits.
///
/// The numbers are typical values: the served size, the alcohol of the whole drink,
/// calories and a rough bar price in Skopje. They are estimates. The size can be changed
/// when adding, and calories and price scale with it.
struct CatalogDrink: Identifiable, Hashable {
    enum Category: String, CaseIterable, Identifiable {
        case cocktails = "Cocktails"
        case beer = "Beer & cider"
        case wine = "Wine & bubbly"
        case spirits = "Spirits & shots"

        var id: String { rawValue }
    }

    var name: String
    /// An emoji, or "img:<name>" for a pixel-art picture in the CocktailIcons folder.
    var icon: String
    var category: Category
    var sizeLiters: Double
    /// Alcohol of the whole drink as served (mixers included).
    var abvPercent: Double
    var kcal: Int
    var priceDenars: Int

    var id: String { name }

    /// Turns it into a drink type for adding. It converts into my default drink by its alcohol:
    /// a drink with 80% of a beer's alcohol counts as 0.8 beers.
    func drinkType(defaultDrink: DrinkType) -> (type: DrinkType, limitPerNight: Double) {
        let type = DrinkType(
            id: UUID(),
            name: name,
            sizeLiters: sizeLiters,
            abvPercent: abvPercent,
            kcal: kcal,
            priceDenars: priceDenars,
            limitPerNight: defaultDrink.limitPerNight,
            icon: icon
        )
        let worth = type.gramsOfAlcohol / max(defaultDrink.gramsOfAlcohol, 0.1)
        let limit = Double(defaultDrink.limitPerNight) / max(worth, 0.01)
        return (type, limit)
    }

    static let all: [CatalogDrink] = cocktails + beers + wines + spirits

    private static let cocktails: [CatalogDrink] = [
        .init(name: "Mojito", icon: "img:cocktail-mojito", category: .cocktails, sizeLiters: 0.25, abvPercent: 8, kcal: 200, priceDenars: 300),
        .init(name: "Aperol Spritz", icon: "img:cocktail-aperol-spritz", category: .cocktails, sizeLiters: 0.25, abvPercent: 9, kcal: 160, priceDenars: 280),
        .init(name: "Hugo", icon: "img:cocktail-hugo", category: .cocktails, sizeLiters: 0.25, abvPercent: 7, kcal: 150, priceDenars: 280),
        .init(name: "Gin & Tonic", icon: "img:cocktail-gin-tonic", category: .cocktails, sizeLiters: 0.3, abvPercent: 7, kcal: 170, priceDenars: 250),
        .init(name: "Cuba Libre", icon: "img:cocktail-cuba-libre", category: .cocktails, sizeLiters: 0.3, abvPercent: 7, kcal: 210, priceDenars: 250),
        .init(name: "Whisky & Cola", icon: "img:cocktail-whisky-cola", category: .cocktails, sizeLiters: 0.3, abvPercent: 7, kcal: 210, priceDenars: 280),
        .init(name: "Vodka & Juice", icon: "img:cocktail-vodka-juice", category: .cocktails, sizeLiters: 0.3, abvPercent: 7, kcal: 190, priceDenars: 250),
        .init(name: "Margarita", icon: "img:cocktail-margarita", category: .cocktails, sizeLiters: 0.15, abvPercent: 19, kcal: 270, priceDenars: 320),
        .init(name: "Cosmopolitan", icon: "img:cocktail-cosmopolitan", category: .cocktails, sizeLiters: 0.15, abvPercent: 18, kcal: 210, priceDenars: 320),
        .init(name: "Martini", icon: "img:cocktail-martini", category: .cocktails, sizeLiters: 0.1, abvPercent: 30, kcal: 180, priceDenars: 350),
        .init(name: "Espresso Martini", icon: "img:cocktail-espresso-martini", category: .cocktails, sizeLiters: 0.12, abvPercent: 20, kcal: 230, priceDenars: 350),
        .init(name: "Daiquiri", icon: "img:cocktail-daiquiri", category: .cocktails, sizeLiters: 0.12, abvPercent: 20, kcal: 190, priceDenars: 300),
        .init(name: "Manhattan", icon: "img:cocktail-manhattan", category: .cocktails, sizeLiters: 0.1, abvPercent: 28, kcal: 190, priceDenars: 350),
        .init(name: "Old Fashioned", icon: "img:cocktail-old-fashioned", category: .cocktails, sizeLiters: 0.1, abvPercent: 32, kcal: 180, priceDenars: 350),
        .init(name: "Negroni", icon: "img:cocktail-negroni", category: .cocktails, sizeLiters: 0.1, abvPercent: 24, kcal: 200, priceDenars: 320),
        .init(name: "Whiskey Sour", icon: "img:cocktail-whiskey-sour", category: .cocktails, sizeLiters: 0.15, abvPercent: 16, kcal: 200, priceDenars: 320),
        .init(name: "Caipirinha", icon: "img:cocktail-caipirinha", category: .cocktails, sizeLiters: 0.2, abvPercent: 15, kcal: 240, priceDenars: 300),
        .init(name: "White Russian", icon: "img:cocktail-white-russian", category: .cocktails, sizeLiters: 0.15, abvPercent: 15, kcal: 320, priceDenars: 300),
        .init(name: "Long Island Iced Tea", icon: "img:cocktail-long-island", category: .cocktails, sizeLiters: 0.3, abvPercent: 12, kcal: 280, priceDenars: 380),
        .init(name: "Piña Colada", icon: "img:cocktail-pina-colada", category: .cocktails, sizeLiters: 0.3, abvPercent: 8, kcal: 450, priceDenars: 350),
        .init(name: "Mai Tai", icon: "img:cocktail-mai-tai", category: .cocktails, sizeLiters: 0.25, abvPercent: 14, kcal: 300, priceDenars: 350),
        .init(name: "Sex on the Beach", icon: "img:cocktail-sex-on-the-beach", category: .cocktails, sizeLiters: 0.3, abvPercent: 8, kcal: 260, priceDenars: 320),
        .init(name: "Tequila Sunrise", icon: "img:cocktail-tequila-sunrise", category: .cocktails, sizeLiters: 0.3, abvPercent: 7, kcal: 230, priceDenars: 300),
        .init(name: "Moscow Mule", icon: "img:cocktail-moscow-mule", category: .cocktails, sizeLiters: 0.3, abvPercent: 7, kcal: 180, priceDenars: 300),
        .init(name: "Paloma", icon: "img:cocktail-paloma", category: .cocktails, sizeLiters: 0.3, abvPercent: 7, kcal: 200, priceDenars: 300),
        .init(name: "Blue Lagoon", icon: "img:cocktail-blue-lagoon", category: .cocktails, sizeLiters: 0.3, abvPercent: 8, kcal: 230, priceDenars: 300),
        .init(name: "Bloody Mary", icon: "img:cocktail-bloody-mary", category: .cocktails, sizeLiters: 0.3, abvPercent: 6, kcal: 150, priceDenars: 300),
        .init(name: "Jägerbomb", icon: "img:cocktail-jagerbomb", category: .cocktails, sizeLiters: 0.3, abvPercent: 5, kcal: 200, priceDenars: 250),
        .init(name: "B-52", icon: "img:cocktail-b-52", category: .cocktails, sizeLiters: 0.03, abvPercent: 27, kcal: 100, priceDenars: 200),
    ]

    private static let beers: [CatalogDrink] = [
        .init(name: "Beer 0.5 L", icon: "img:drink-beer", category: .beer, sizeLiters: 0.5, abvPercent: 5, kcal: 215, priceDenars: 150),
        .init(name: "Beer 0.33 L", icon: "img:drink-beer-small", category: .beer, sizeLiters: 0.33, abvPercent: 5, kcal: 140, priceDenars: 120),
        .init(name: "Craft beer / IPA", icon: "img:drink-ipa", category: .beer, sizeLiters: 0.33, abvPercent: 6.5, kcal: 200, priceDenars: 200),
        .init(name: "Dark beer", icon: "img:drink-dark-beer", category: .beer, sizeLiters: 0.5, abvPercent: 5.5, kcal: 240, priceDenars: 170),
        .init(name: "Radler", icon: "img:drink-radler", category: .beer, sizeLiters: 0.5, abvPercent: 2.5, kcal: 170, priceDenars: 150),
        .init(name: "Cider", icon: "img:drink-cider", category: .beer, sizeLiters: 0.33, abvPercent: 4.5, kcal: 160, priceDenars: 180),
        .init(name: "Alcohol-free beer", icon: "img:drink-alcohol-free", category: .beer, sizeLiters: 0.5, abvPercent: 0.5, kcal: 100, priceDenars: 150),
    ]

    private static let wines: [CatalogDrink] = [
        .init(name: "Red wine", icon: "img:drink-red-wine", category: .wine, sizeLiters: 0.15, abvPercent: 13, kcal: 125, priceDenars: 200),
        .init(name: "White wine", icon: "img:drink-white-wine", category: .wine, sizeLiters: 0.15, abvPercent: 12, kcal: 120, priceDenars: 200),
        .init(name: "Rosé", icon: "img:drink-rose", category: .wine, sizeLiters: 0.15, abvPercent: 12, kcal: 120, priceDenars: 200),
        .init(name: "Spritzer (wine + soda)", icon: "img:drink-spritzer", category: .wine, sizeLiters: 0.25, abvPercent: 6, kcal: 100, priceDenars: 180),
        .init(name: "Prosecco", icon: "img:drink-prosecco", category: .wine, sizeLiters: 0.1, abvPercent: 11, kcal: 80, priceDenars: 220),
        .init(name: "Champagne", icon: "img:drink-champagne", category: .wine, sizeLiters: 0.1, abvPercent: 12, kcal: 85, priceDenars: 450),
    ]

    private static let spirits: [CatalogDrink] = [
        .init(name: "Rakija", icon: "img:drink-shot-clear", category: .spirits, sizeLiters: 0.05, abvPercent: 40, kcal: 110, priceDenars: 100),
        .init(name: "Mastika", icon: "img:drink-shot-clear", category: .spirits, sizeLiters: 0.05, abvPercent: 40, kcal: 110, priceDenars: 120),
        .init(name: "Vodka", icon: "img:drink-shot-clear", category: .spirits, sizeLiters: 0.04, abvPercent: 40, kcal: 90, priceDenars: 150),
        .init(name: "Tequila", icon: "img:drink-tequila", category: .spirits, sizeLiters: 0.04, abvPercent: 38, kcal: 90, priceDenars: 180),
        .init(name: "Whisky", icon: "img:drink-whisky", category: .spirits, sizeLiters: 0.04, abvPercent: 40, kcal: 95, priceDenars: 220),
        .init(name: "Gin", icon: "img:drink-shot-clear", category: .spirits, sizeLiters: 0.04, abvPercent: 40, kcal: 95, priceDenars: 180),
        .init(name: "Rum", icon: "img:drink-shot", category: .spirits, sizeLiters: 0.04, abvPercent: 40, kcal: 95, priceDenars: 180),
        .init(name: "Jägermeister", icon: "img:drink-jager", category: .spirits, sizeLiters: 0.04, abvPercent: 35, kcal: 100, priceDenars: 180),
        .init(name: "Ouzo", icon: "img:drink-ouzo", category: .spirits, sizeLiters: 0.05, abvPercent: 40, kcal: 110, priceDenars: 150),
        .init(name: "Baileys", icon: "img:drink-baileys", category: .spirits, sizeLiters: 0.04, abvPercent: 17, kcal: 130, priceDenars: 200),
    ]
}
