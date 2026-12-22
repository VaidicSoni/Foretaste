import Foundation
import Observation
import SwiftUI

/// Walks through the demo story, scanning each sample for the bundled
/// Rivera family (not the person's own household, so the story always
/// plays out the same way).
@Observable
@MainActor
final class GuidedDemoViewModel {
    let steps = GuidedDemoStep.all
    var index = 0
    private(set) var results: [Int: ScanResult] = [:]
    private(set) var isScanning = false

    var step: GuidedDemoStep { steps[index] }
    var isLast: Bool { index == steps.count - 1 }
    var currentResult: ScanResult? { results[step.id] }

    func next() { if !isLast { index += 1 } }
    func back() { if index > 0 { index -= 1 } }

    func scanCurrentStep(app: AppModel) async {
        guard let sample = step.sample, results[step.id] == nil, !isScanning,
              let image = sample.renderImage()
        else { return }
        let stepID = step.id
        isScanning = true
        defer { isScanning = false }
        let result = await app.scan(
            image,
            for: app.demoHousehold.people,
            dishHint: sample.dishHint,
            allowAI: step.allowAI
        )
        withAnimation(.smooth) { results[stepID] = result }
    }

    func usedAI(app: AppModel) -> Bool { step.allowAI && app.isAIActive }
}
