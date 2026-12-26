import SwiftData
import SwiftUI
import UIKit

/// One past scan: the photo, what each person got then, and a button to
/// check the same photo again for whoever is eating now.
struct HistoryDetailView: View {
    let record: ScanRecord

    @Environment(AppModel.self) private var app
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmsDelete = false
    @Query(sort: \Person.sortIndex) private var people: [Person]
    @State private var recheck: ScanResult?
    @State private var isChecking = false

    private var diners: [PersonProfile] { app.table.people(from: people.map(\.profile)) }
    private var uiImage: UIImage? { record.imageData.flatMap(UIImage.init(data:)) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(record.foodName)
                        .font(.largeTitle.weight(.bold))
                    Text(record.date.formatted(date: .complete, time: .shortened))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)

                VStack(spacing: 12) {
                    ForEach(record.verdicts, id: \.self) { verdict in
                        RecordedVerdictRow(verdict: verdict)
                    }
                }

                if let uiImage {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: 24))
                        .opacity(isChecking ? 0.5 : 1)
                        .overlay {
                            if isChecking { ProgressView().controlSize(.large) }
                        }
                        .accessibilityLabel("Photo of \(record.foodName)")
                }

                Text("These were the results when you scanned. Household details or guests may have changed since; check again to see today's answer.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                DisclaimerFooter()
            }
            .padding()
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(record.foodName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Delete", systemImage: "trash", role: .destructive) { confirmsDelete = true }
                    // Attached to the button so the question appears next to it.
                    .confirmationDialog("Delete this scan?", isPresented: $confirmsDelete, titleVisibility: .visible) {
                        Button("Delete", role: .destructive) {
                            context.delete(record)
                            try? context.save()
                            dismiss()
                        }
                    }
            }
        }
        .safeAreaBar(edge: .bottom) {
            Button {
                Task { await checkAgain() }
            } label: {
                Label(isChecking ? "Checking…" : "Check again for who's eating now", systemImage: "arrow.clockwise")
                    .font(.headline)
                    .foregroundStyle(Color.onAccent)
                    .frame(maxWidth: .infinity, minHeight: 34)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .disabled(isChecking || uiImage == nil || diners.isEmpty)
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .navigationDestination(item: $recheck) { result in
            ResultView(result: result, useAI: app.isAIActive)
        }
    }

    private func checkAgain() async {
        guard let cgImage = uiImage?.cgImage else { return }
        isChecking = true
        defer { isChecking = false }
        recheck = await app.scan(cgImage, for: diners)
    }
}
