import CoreGraphics
import Foundation
import FoundationModels

/// Reads a nutrition panel with the on-device model, from the photo cropped
/// to the table plus the table's cells as text.
///
/// A panel's meaning is in its layout (which number belongs to which row
/// and column), so here the model does see the image. It's cropped to the
/// table first because the framework scales images down, and small print
/// would otherwise become unreadable. Every amount it returns must appear in
/// the cells Vision read, or it's dropped.
nonisolated struct NutritionReader: Sendable {
    enum ReadError: Error {
        case unavailable
    }

    private static let instructions = """
        You read nutrition panels on food packages. Copy amounts exactly as \
        printed. If the panel has a per 100 g or 100 ml column, use that \
        column; otherwise use the per serving amounts. Never estimate or \
        calculate a value that isn't printed.
        """

    @concurrent
    func read(_ table: NutritionTable, in image: CGImage) async throws -> Nutrition {
        guard AIAvailability.current.isAvailable else { throw ReadError.unavailable }
        let photo = table.box.flatMap { Self.crop(image, to: $0) } ?? image
        let cells = String(table.text.prefix(2500))

        let session = LanguageModelSession(instructions: Self.instructions)
        let response = try await session.respond(
            generating: GeneratedNutrition.self,
            options: GenerationOptions(samplingMode: .greedy)
        ) {
            "Read this nutrition panel."
            Attachment(photo)
            "Its cells, row by row, for exact spelling:"
            cells.isEmpty ? "(no text found)" : cells
        }
        return Self.nutrition(from: response.content, table: table)
    }

    /// Turns the model's reading into numbers, keeping only amounts that
    /// are really printed in the table.
    static func nutrition(from generated: GeneratedNutrition, table: NutritionTable) -> Nutrition {
        let printed = squeezed(table.text)
        var amounts: [Nutrient: NutrientAmount] = [:]
        for row in generated.rows {
            guard !row.amount.isEmpty, printed.contains(squeezed(row.amount)) else { continue }
            let (nutrient, isSalt) = convert(row.nutrient)
            let numbers = NutritionParser.numbers(in: NutritionParser.fold(row.amount + " " + row.percentDailyValue))
            guard var reading = NutritionParser.reading(for: nutrient, numbers: numbers, column: 0, isSalt: isSalt)
            else { continue }
            // A % the model reports must be printed too.
            if !row.percentDailyValue.isEmpty && !printed.contains(squeezed(row.percentDailyValue)) {
                reading.percentDailyValue = nil
            }
            if generated.isPer100 { reading.percentDailyValue = nil }
            if amounts[nutrient] == nil || amounts[nutrient]?.isFromSalt == true { amounts[nutrient] = reading }
        }
        return Nutrition(
            basis: generated.isPer100 ? .per100 : .perServing,
            servingSize: generated.servingSize.isEmpty ? nil : generated.servingSize,
            amounts: Nutrient.allCases.compactMap { amounts[$0] },
            reader: .model
        ).withComputedDailyValues()
    }

    private static func convert(_ name: GeneratedNutrientName) -> (Nutrient, isSalt: Bool) {
        switch name {
        case .calories: (.calories, false)
        case .totalFat: (.totalFat, false)
        case .saturatedFat: (.saturatedFat, false)
        case .sodium: (.sodium, false)
        case .salt: (.sodium, true)
        case .totalCarbohydrate: (.totalCarbohydrate, false)
        case .totalSugars: (.totalSugars, false)
        case .addedSugars: (.addedSugars, false)
        case .protein: (.protein, false)
        case .potassium: (.potassium, false)
        }
    }

    /// Lowercase with no spaces, so "890 mg" matches "890mg".
    static func squeezed(_ text: String) -> String {
        text.lowercased().filter { !$0.isWhitespace && $0 != "|" }
    }

    /// The table plus a small margin, in pixels.
    private static func crop(_ image: CGImage, to box: CGRect) -> CGImage? {
        let width = CGFloat(image.width), height = CGFloat(image.height)
        let rect = CGRect(x: box.minX * width, y: box.minY * height, width: box.width * width, height: box.height * height)
            .insetBy(dx: -0.03 * width, dy: -0.03 * height)
            .intersection(CGRect(x: 0, y: 0, width: width, height: height))
        guard !rect.isEmpty else { return nil }
        return image.cropping(to: rect.integral)
    }
}
