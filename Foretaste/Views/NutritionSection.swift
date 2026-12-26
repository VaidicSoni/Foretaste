import SwiftUI

/// "Nutrition facts": the amounts read from the nutrition panel, with
/// "High" marked by an icon and a word (never colour alone), and the photo
/// with the table outlined so the numbers can be checked against it.
struct NutritionSection: View {
    let nutrition: Nutrition
    let image: CGImage?
    let tableBox: CGRect?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Nutrition facts")
                .font(.title3.weight(.bold))
                .accessibilityAddTraits(.isHeader)

            if nutrition.isReadable {
                Text(basisText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ForEach(nutrition.amounts, id: \.nutrient) { reading in
                    row(for: reading)
                    if reading.nutrient != nutrition.amounts.last?.nutrient { Divider() }
                }
                Text(footnote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Label("The nutrition panel couldn't be read. Try a flatter, closer photo with less glare.",
                      systemImage: "exclamationmark.magnifyingglass")
                    .font(.subheadline)
            }

            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .overlay { tableOutline }
                    .clipShape(.rect(cornerRadius: 16))
                    .frame(maxHeight: 280)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .themedCard(cornerRadius: 28)
    }

    private var basisText: String {
        switch nutrition.basis {
        case .perServing:
            nutrition.servingSize.map { "Per serving: \($0)" } ?? "Per serving"
        case .per100:
            "Per 100 g or 100 ml"
        }
    }

    private var footnote: String {
        var text = nutrition.basis == .perServing
            ? "“High” marks fat, sodium or sugars at 20% of the Daily Value or more in one serving (FDA)."
            : "“High” marks fat, salt or sugars over the UK per-100 g limits."
        if nutrition.reader == .model {
            text += " Read with Apple Intelligence; every number was found in the panel's text."
        }
        return text
    }

    private func row(for reading: NutrientAmount) -> some View {
        let isHigh = reading.nutrient.isOneToLimit && NutrientThresholds.isHigh(reading, basis: nutrition.basis)
        let percent = reading.percentDailyValue.map { "\($0.formatted(.number.precision(.fractionLength(0))))%" }
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(reading.isFromSalt ? "Sodium (from salt)" : reading.nutrient.title)
                .font(.subheadline)
            Spacer(minLength: 8)
            if isHigh {
                Label("High", systemImage: "arrow.up.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Level.caution.color)
            }
            Text(reading.amountText ?? "–")
                .font(.subheadline.monospacedDigit())
            if let percent {
                Text(percent)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 44, alignment: .trailing)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText(reading, percent: percent, isHigh: isHigh))
    }

    private func accessibilityText(_ reading: NutrientAmount, percent: String?, isHigh: Bool) -> String {
        var parts = [reading.nutrient.title, reading.amountText ?? "amount not printed"]
        if let percent { parts.append("\(percent) of the Daily Value") }
        if isHigh { parts.append("High") }
        return parts.joined(separator: ", ")
    }

    private var tableOutline: some View {
        GeometryReader { proxy in
            if let box = tableBox {
                // A little outside the table, so the line doesn't cover its text.
                let rect = CGRect(x: box.minX * proxy.size.width, y: box.minY * proxy.size.height,
                                  width: box.width * proxy.size.width, height: box.height * proxy.size.height)
                    .insetBy(dx: -6, dy: -6)
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(.tint, lineWidth: 3)
                    .frame(width: rect.width, height: rect.height)
                    .offset(x: rect.minX, y: rect.minY)
            }
        }
    }
}
