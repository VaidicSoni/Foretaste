import SwiftUI

/// Draws a US-style "Nutrition Facts" panel for a demo sample. Rendered
/// off-screen to an image and read by the real Vision pipeline, so it uses
/// fixed sizes and fixed light colours, like a real package.
struct NutritionPanelArtView: View {
    let art: DemoNutritionArt

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Nutrition Facts")
                .font(.system(size: 52, weight: .black))
            rule(2)
            Text("Serving size \(art.servingSize)")
                .font(.system(size: 26, weight: .bold))
                .padding(.vertical, 6)
            rule(14)
            HStack(alignment: .lastTextBaseline) {
                Text("Calories").font(.system(size: 36, weight: .black))
                Spacer()
                Text(art.calories).font(.system(size: 48, weight: .black))
            }
            rule(7)
            HStack {
                Spacer()
                Text("% Daily Value*").font(.system(size: 22, weight: .bold))
            }
            .padding(.vertical, 4)
            ForEach(art.rows, id: \.self) { row in
                rule(1)
                HStack {
                    Text(row.name)
                        .font(.system(size: 26, weight: row.isIndented ? .regular : .bold))
                    if !row.amount.isEmpty {
                        Text(row.amount).font(.system(size: 26))
                    }
                    Spacer()
                    Text(row.percent).font(.system(size: 26, weight: .bold))
                }
                .padding(.leading, row.isIndented ? 28 : 0)
                .padding(.vertical, 6)
            }
            rule(7)
            Text("* The % Daily Value (DV) tells you how much a nutrient in a serving of food contributes to a daily diet. 2,000 calories a day is used for general nutrition advice.")
                .font(.system(size: 18))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
        }
        .foregroundStyle(.black)
        .padding(24)
        .overlay(Rectangle().strokeBorder(.black, lineWidth: 3))
        .padding(40)
        .frame(width: 760)
        .background(Color(white: 0.98))
        .environment(\.colorScheme, .light)
    }

    private func rule(_ height: CGFloat) -> some View {
        Rectangle().fill(.black).frame(height: height)
    }
}

#Preview("Nutrition panel") {
    if let art = DemoSample.tomatoSoup.nutritionArt {
        NutritionPanelArtView(art: art)
    }
}
