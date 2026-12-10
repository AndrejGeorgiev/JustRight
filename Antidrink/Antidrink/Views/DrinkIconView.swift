import SwiftUI
import UIKit

/// A drink's icon. Either an emoji ("🍺") or one of the pixel-art pictures in the app
/// ("img:cocktail-mojito", from the CocktailIcons folder). Pixel art is drawn sharp, not blurred.
struct DrinkIconView: View {
    let icon: String
    var size: CGFloat = 30

    var body: some View {
        if icon.hasPrefix("img:"), let image = UIImage(named: String(icon.dropFirst(4))) {
            Image(uiImage: image)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(width: size * 1.25, height: size * 1.25)
        } else {
            Text(icon.hasPrefix("img:") ? "🍹" : icon)
                .font(.system(size: size))
        }
    }
}
