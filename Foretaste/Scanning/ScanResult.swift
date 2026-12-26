import CoreGraphics
import Foundation

/// Everything from one scan: the photo, what was read, and the verdicts.
nonisolated struct ScanResult: Identifiable, Hashable, Sendable {
    /// How the label was read, shown to the user for transparency.
    nonisolated enum ReadMethod: String, Sendable {
        case appleIntelligence
        case textRecognition
        case dishGuess
        /// One plain food recognized from the photo (an apple), checked as itself.
        case wholeFood
        /// Typed or pasted by the person, so there's nothing to misread.
        case typed

        var title: String {
            switch self {
            case .appleIntelligence: "Read with Apple Intelligence, checked against the label text"
            case .textRecognition: "Read with on-device text recognition"
            case .dishGuess: "No label found — typical ingredients for this food"
            case .wholeFood: "A whole food, recognized from the photo"
            case .typed: "Typed in by you"
            }
        }

        var symbolName: String {
            switch self {
            case .appleIntelligence: "apple.intelligence"
            case .textRecognition: "text.viewfinder"
            case .dishGuess: "fork.knife"
            case .wholeFood: "leaf"
            case .typed: "keyboard"
            }
        }
    }

    let id = UUID()
    var image: CGImage
    var ocr: OCRResult
    var assessment: SafetyAssessment
    var readMethod: ReadMethod
    /// Extra photos from a multi-photo scan.
    var frontImage: CGImage?
    var nutritionImage: CGImage?
    /// Where the nutrition table is on `nutritionImage`, to outline it.
    var nutritionTableBox: CGRect?
    var date = Date()

    // Each scan is unique, so identity is enough for navigation; comparing
    // whole images would be slow and pointless.
    static func == (lhs: ScanResult, rhs: ScanResult) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
