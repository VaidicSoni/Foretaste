import Foundation

/// One beat of the guided demo story.
struct GuidedDemoStep: Identifiable {
    let id: Int
    let title: String
    let story: String
    /// The sample scanned on this step; nil for the opening and closing cards.
    let sample: DemoSample?
    /// False on the step that shows Foretaste working without Apple Intelligence.
    var allowAI = true

    static let all: [GuidedDemoStep] = [
        GuidedDemoStep(
            id: 0,
            title: "Meet the Riveras",
            story: "Maya is seven and has a severe peanut allergy. Her dad takes warfarin, a blood thinner, so some foods affect his medicine.",
            sample: nil
        ),
        GuidedDemoStep(
            id: 1,
            title: "Hidden in the list",
            story: "Grandma brought shortbread cookies. The peanuts are buried halfway down a long ingredient list.",
            sample: .peanutShortbread
        ),
        GuidedDemoStep(
            id: 2,
            title: "A healthy snack",
            story: "Dad picks up kale chips. Healthy for most people, but kale is rich in vitamin K.",
            sample: .kaleChips
        ),
        GuidedDemoStep(
            id: 3,
            title: "No label at all",
            story: "At the school bake sale, the cookies come on a paper plate.",
            sample: .bakeryCookie
        ),
        GuidedDemoStep(
            id: 4,
            title: "Without Apple Intelligence",
            story: "The same cookie label, read only with on-device text recognition. The same rules decide, so the answer for Maya doesn't change.",
            sample: .peanutShortbread,
            allowAI: false
        ),
        GuidedDemoStep(
            id: 5,
            title: "Know before you bite",
            story: "Every bite, checked for everyone at the table.",
            sample: nil
        ),
    ]
}
