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

    /// Renders the sample to an image for the scan pipeline.
    @MainActor
    func renderImage() -> CGImage? {
        let renderer = ImageRenderer(content: DemoSampleArtView(art: art))
        renderer.scale = 2
        return renderer.cgImage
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
    static let frenchCookie = DemoSample(
        id: "french_cookie",
        title: "French cookies",
        detail: "Sablés aux cacahuètes",
        symbol: "birthday.cake",
        art: .label(DemoLabelArt(
            brand: "Biscuiterie du Port",
            product: "Sablés Cacahuète",
            flavor: "Pur beurre",
            bodyLines: [
                "Ingrédients : farine de blé, sucre, beurre, ARACHIDES (12 %), œufs, sel, poudres à lever : carbonates de sodium.",
                "Peut contenir des traces de fruits à coque."
            ],
            footer: "Poids net : 150 g",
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

    static let germanChocolate = DemoSample(
        id: "german_chocolate",
        title: "German chocolate",
        detail: "Vollmilch mit Haselnüssen",
        symbol: "rectangle.split.3x3",
        art: .label(DemoLabelArt(
            brand: "Alpenhof",
            product: "Vollmilch-Schokolade",
            flavor: "mit ganzen Haselnüssen",
            bodyLines: [
                "Zutaten: Zucker, Kakaobutter, Vollmilchpulver, Haselnüsse (15 %), Kakaomasse, Emulgator: Lecithine (Soja), Aroma.",
                "Kann Spuren von Erdnüssen enthalten."
            ],
            footer: "Nettogewicht: 100 g",
            tint: Color(red: 0.36, green: 0.2, blue: 0.12)
        ))
    )

    static let japaneseCrackers = DemoSample(
        id: "japanese_crackers",
        title: "Japanese crackers",
        detail: "ピーナッツせんべい",
        symbol: "circle.grid.2x2",
        art: .label(DemoLabelArt(
            brand: "米菓本舗",
            product: "ピーナッツせんべい",
            flavor: "しお味",
            bodyLines: [
                "原材料名：小麦粉、砂糖、落花生、植物油脂、食塩、膨張剤",
                "（一部に小麦・落花生を含む）"
            ],
            footer: "内容量：12枚",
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

    /// Every bundled sample, in the order shown in the picker.
    static let all: [DemoSample] = [
        frenchCookie, kaleChips, bakeryCookie, germanChocolate, japaneseCrackers, grapefruitSoda
    ]
}
