import SwiftUI

/// A bundled sample "photo" for trying Foretaste without a camera.
///
/// Samples are drawn with SwiftUI and rendered to an image at runtime, so the
/// real OCR → reader → engine pipeline runs on them exactly as on a photo,
/// fully offline, on any device.
struct DemoSample: Identifiable, Hashable {
    enum Art: Hashable {
        /// A printed package label.
        case label(DemoLabelArt)
        /// Food with no label, drawn as an illustration.
        case cookieOnPlate
    }

    let id: String
    let title: String
    let detail: String
    let symbol: String
    let art: Art
    /// Dish id used when there's no label (see `common_dishes.json`).
    var dishHint: String?
    /// A second photo, of the nutrition panel, for a scan in steps.
    var nutritionArt: DemoNutritionArt?

    /// Renders the sample to an image for the scan pipeline.
    @MainActor
    func renderImage() -> CGImage? {
        let renderer = ImageRenderer(content: DemoSampleArtView(art: art))
        renderer.scale = 2
        return renderer.cgImage
    }

    /// Every photo of the sample: the label, plus the nutrition panel if it has one.
    @MainActor
    func renderPhotos() -> ScanPhotos? {
        guard let label = renderImage() else { return nil }
        var nutrition: CGImage?
        if let nutritionArt {
            let renderer = ImageRenderer(content: NutritionPanelArtView(art: nutritionArt))
            renderer.scale = 2
            nutrition = renderer.cgImage
        }
        return ScanPhotos(ingredients: label, nutrition: nutrition)
    }
}

/// Text and colours for a drawn package label.
struct DemoLabelArt: Hashable {
    var brand: String
    var product: String
    var flavor: String
    var bodyLines: [String]
    var footer: String
    var tint: Color
}

extension DemoSample {
    static let peanutShortbread = DemoSample(
        id: "peanut_shortbread",
        title: "Shortbread cookies",
        detail: "Peanuts hidden in the list",
        symbol: "birthday.cake",
        art: .label(DemoLabelArt(
            brand: "Harbor Bakehouse",
            product: "BUTTER SHORTBREAD",
            flavor: "Classic Recipe",
            bodyLines: [
                "INGREDIENTS: Wheat flour, sugar, butter, peanuts (12%), eggs, salt, raising agent: sodium carbonates.",
                "May contain traces of tree nuts."
            ],
            footer: "Net Wt 5.3 oz (150 g)",
            tint: Color(red: 0.12, green: 0.27, blue: 0.55)
        ))
    )

    static let kaleChips = DemoSample(
        id: "kale_chips",
        title: "Kale chips",
        detail: "Sea salt kale chips",
        symbol: "leaf",
        art: .label(DemoLabelArt(
            brand: "Green Crunch",
            product: "KALE CHIPS",
            flavor: "Sea Salt",
            bodyLines: [
                "INGREDIENTS: Kale, sunflower oil, nutritional yeast, sea salt."
            ],
            footer: "Net Wt 2 oz (57 g)",
            tint: Color(red: 0.16, green: 0.45, blue: 0.22)
        ))
    )

    static let bakeryCookie = DemoSample(
        id: "bakery_cookie",
        title: "Bakery cookie",
        detail: "No label at all",
        symbol: "fork.knife",
        art: .cookieOnPlate,
        dishHint: "cookie"
    )

    static let hazelnutChocolate = DemoSample(
        id: "hazelnut_chocolate",
        title: "Milk chocolate",
        detail: "A \u{201C}may contain\u{201D} warning",
        symbol: "rectangle.split.3x3",
        art: .label(DemoLabelArt(
            brand: "Alpine Valley",
            product: "MILK CHOCOLATE",
            flavor: "with Whole Hazelnuts",
            bodyLines: [
                "INGREDIENTS: Sugar, cocoa butter, whole milk powder, hazelnuts (15%), cocoa mass, emulsifier: soy lecithin, natural flavor.",
                "May contain traces of peanuts."
            ],
            footer: "Net Wt 3.5 oz (100 g)",
            tint: Color(red: 0.36, green: 0.2, blue: 0.12)
        ))
    )

    static let riceCrackers = DemoSample(
        id: "rice_crackers",
        title: "Rice crackers",
        detail: "Peanut in the \u{201C}Contains\u{201D} line",
        symbol: "circle.grid.2x2",
        art: .label(DemoLabelArt(
            brand: "Golden Field",
            product: "RICE CRACKERS",
            flavor: "Lightly Salted",
            bodyLines: [
                "INGREDIENTS: Rice flour, wheat flour, sugar, peanuts, vegetable oil, salt, leavening agent.",
                "CONTAINS: WHEAT, PEANUTS."
            ],
            footer: "12 crackers",
            tint: Color(red: 0.7, green: 0.18, blue: 0.16)
        ))
    )

    static let grapefruitSoda = DemoSample(
        id: "grapefruit_soda",
        title: "Grapefruit soda",
        detail: "Zero sugar sparkling drink",
        symbol: "takeoutbag.and.cup.and.straw",
        art: .label(DemoLabelArt(
            brand: "Fizzworks",
            product: "SPARKLING GRAPEFRUIT",
            flavor: "Zero Sugar",
            bodyLines: [
                "INGREDIENTS: Carbonated water, grapefruit juice, citric acid, natural flavors, aspartame, potassium sorbate.",
                "PHENYLKETONURICS: CONTAINS PHENYLALANINE."
            ],
            footer: "12 FL OZ (355 mL)",
            tint: Color(red: 0.85, green: 0.35, blue: 0.4)
        ))
    )

    /// Two photos: the ingredient list and the nutrition panel, as a scan
    /// in steps would take them.
    static let tomatoSoup = DemoSample(
        id: "tomato_soup",
        title: "Tomato soup",
        detail: "Two photos: ingredients and nutrition facts",
        symbol: "chart.bar.doc.horizontal",
        art: .label(DemoLabelArt(
            brand: "Hearth & Field",
            product: "TOMATO SOUP",
            flavor: "Condensed",
            bodyLines: [
                "INGREDIENTS: Tomato puree (water, tomato paste), high fructose corn syrup, wheat flour, salt, potassium chloride, citric acid, natural flavoring."
            ],
            footer: "Net Wt 10.75 oz (305 g)",
            tint: Color(red: 0.72, green: 0.16, blue: 0.12)
        )),
        nutritionArt: DemoNutritionArt(
            servingSize: "1/2 cup (120mL)",
            calories: "90",
            rows: [
                .init(name: "Total Fat", amount: "0g", percent: "0%"),
                .init(name: "Sodium", amount: "890mg", percent: "39%"),
                .init(name: "Total Carbohydrate", amount: "20g", percent: "7%"),
                .init(name: "Total Sugars", amount: "12g", percent: "", isIndented: true),
                .init(name: "Includes 10g Added Sugars", amount: "", percent: "20%", isIndented: true),
                .init(name: "Protein", amount: "2g", percent: ""),
                .init(name: "Potassium", amount: "310mg", percent: "6%")
            ]
        )
    )

    /// Every bundled sample, in the order shown in the picker.
    static let all: [DemoSample] = [
        peanutShortbread, kaleChips, bakeryCookie, hazelnutChocolate, riceCrackers, grapefruitSoda, tomatoSoup
    ]
}
