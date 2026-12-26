import Testing
@testable import Foretaste

/// Real packaged-food labels are mostly made of a few hundred everyday
/// ingredients. Each one Foretaste doesn't know shows up as "Unrecognized"
/// and makes the result less certain, so the most common ones must all be
/// recognized. (Found by scanning real labels on a phone.)
@Suite("Common label ingredients")
struct CommonIngredientCoverageTests {
    static let common = [
        "enriched flour", "enriched wheat flour", "niacin", "reduced iron", "thiamine mononitrate", "riboflavin",
        "folic acid", "high fructose corn syrup", "corn syrup", "sugar", "cane sugar", "brown sugar", "dextrose",
        "maltodextrin", "modified corn starch", "modified food starch", "corn starch", "potato starch",
        "tapioca starch", "soybean oil", "canola oil", "palm oil", "palm kernel oil", "sunflower oil",
        "vegetable oil", "cottonseed oil", "hydrogenated soybean oil", "partially hydrogenated soybean oil",
        "salt", "sea salt", "baking soda", "leavening", "sodium bicarbonate", "sodium acid pyrophosphate",
        "monocalcium phosphate", "calcium carbonate", "natural flavor", "natural flavors", "artificial flavor",
        "natural and artificial flavors", "vanilla extract", "vanillin", "soy lecithin", "sunflower lecithin",
        "mono and diglycerides", "mono- and diglycerides", "polysorbate 80", "citric acid", "malic acid",
        "lactic acid", "ascorbic acid", "sodium benzoate", "potassium sorbate", "sorbic acid",
        "calcium propionate", "tbhq", "bht", "mixed tocopherols", "tocopherols", "rosemary extract",
        "xanthan gum", "guar gum", "gellan gum", "carrageenan", "pectin", "gelatin", "cellulose gum",
        "microcrystalline cellulose", "caramel color", "red 40", "yellow 5", "yellow 6", "blue 1",
        "titanium dioxide", "annatto", "turmeric", "paprika extract", "beta carotene", "whey",
        "whey protein concentrate", "nonfat milk", "skim milk", "milk powder", "whole milk", "cream", "butter",
        "buttermilk", "cheese", "cheddar cheese", "milk chocolate", "cocoa", "cocoa powder",
        "cocoa processed with alkali", "chocolate liquor", "unsweetened chocolate", "semisweet chocolate chips",
        "peanuts", "peanut butter", "almonds", "cashews", "walnuts", "pecans", "hazelnuts", "coconut",
        "coconut oil", "eggs", "egg whites", "whole eggs", "yeast", "yeast extract", "malted barley flour",
        "barley malt", "oats", "whole grain oats", "rice", "rice flour", "whole wheat flour", "wheat gluten",
        "soy protein isolate", "soy flour", "honey", "molasses", "invert sugar", "glucose syrup", "fructose",
        "sucralose", "acesulfame potassium", "stevia leaf extract", "aspartame", "water", "carbonated water",
        "phosphoric acid", "caffeine", "spices", "garlic powder", "onion powder", "tomato paste", "vinegar",
        "distilled vinegar", "mustard", "msg", "monosodium glutamate", "disodium inosinate",
        "disodium guanylate", "sodium phosphate", "potassium chloride", "zinc oxide", "vitamin d3",
        "vitamin a palmitate", "pyridoxine hydrochloride", "calcium", "iron", "raisins", "dried cranberries",
        "chicory root fiber", "inulin", "pea protein",
    ]

    @Test func everyCommonIngredientIsRecognized() {
        let missing = Self.common.filter { TestSupport.graph.matches(in: $0).isEmpty }
        #expect(missing.isEmpty, "Missing \(missing.count): \(missing.joined(separator: " | "))")
    }
}
