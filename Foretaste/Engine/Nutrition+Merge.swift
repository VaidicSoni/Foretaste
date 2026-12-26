import Foundation

extension Nutrition {
    /// Combines the rule-based reading with the model's (already checked
    /// against the printed table).
    ///
    /// The rules' reading is the base. The model fills gaps, and where both
    /// read a nutrient differently the higher amount is kept: overstating
    /// sodium leads to a "check this" caution, understating it to a missed one.
    /// If they disagree about the basis (per serving or per 100 g), the
    /// model's numbers may come from another column, so they're ignored.
    nonisolated func merged(with model: Nutrition?) -> Nutrition {
        guard let model, model.isReadable else { return self }
        guard isReadable else { return model }
        guard model.basis == basis else { return self }

        var result = self
        for reading in model.amounts {
            if let index = result.amounts.firstIndex(where: { $0.nutrient == reading.nutrient }) {
                let current = result.amounts[index]
                if (reading.amount ?? 0) > (current.amount ?? 0) { result.amounts[index].amount = reading.amount }
                if (reading.percentDailyValue ?? 0) > (current.percentDailyValue ?? 0) {
                    result.amounts[index].percentDailyValue = reading.percentDailyValue
                }
            } else {
                result.amounts.append(reading)
                result.reader = .model
            }
        }
        result.servingSize = servingSize ?? model.servingSize
        result.amounts.sort { Nutrient.allCases.firstIndex(of: $0.nutrient) ?? 0 < Nutrient.allCases.firstIndex(of: $1.nutrient) ?? 0 }
        return result.withComputedDailyValues()
    }
}
