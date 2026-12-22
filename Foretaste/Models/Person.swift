import Foundation
import SwiftData

/// A member of the household whose food needs Foretaste checks.
///
/// All medical information stays on device in SwiftData; nothing is synced.
@Model
final class Person {
    /// Stable id used to link engine verdicts back to this person.
    var uid: String
    var name: String
    /// An emoji shown as the person's avatar.
    var avatar: String
    var lifeStage: LifeStage
    var allergies: [AllergyEntry]
    /// Condition ids from the ingredient graph, e.g. "celiac", "ckd", "pku".
    var conditions: [String]
    /// Medication ids from the ingredient graph, e.g. "warfarin", "maoi".
    var medications: [String]
    /// Diet ids from the ingredient graph, e.g. "vegan", "halal".
    var diets: [String]
    /// Keeps the household in a stable, user-chosen order.
    var sortIndex: Int

    init(
        name: String,
        avatar: String = "🙂",
        lifeStage: LifeStage = .adult,
        allergies: [AllergyEntry] = [],
        conditions: [String] = [],
        medications: [String] = [],
        diets: [String] = [],
        sortIndex: Int = 0
    ) {
        self.uid = UUID().uuidString
        self.name = name
        self.avatar = avatar
        self.lifeStage = lifeStage
        self.allergies = allergies
        self.conditions = conditions
        self.medications = medications
        self.diets = diets
        self.sortIndex = sortIndex
    }

    /// A plain value copy the safety engine can use off the main actor.
    var profile: PersonProfile {
        PersonProfile(
            id: uid,
            name: name,
            avatar: avatar,
            lifeStage: lifeStage,
            allergies: allergies,
            conditions: conditions,
            medications: medications,
            diets: diets
        )
    }
}
