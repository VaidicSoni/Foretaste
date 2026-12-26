import SwiftData
import SwiftUI

/// Past scans, newest first, grouped by day.
struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ScanRecord.date, order: .reverse) private var records: [ScanRecord]
    @AppStorage(ScanHistoryStore.isEnabledKey) private var keepsHistory = true
    @State private var search = ""
    @State private var confirmsClear = false

    private var filtered: [ScanRecord] {
        guard !search.isEmpty else { return records }
        return records.filter { record in
            record.foodName.localizedStandardContains(search)
                || record.verdicts.contains { $0.name.localizedStandardContains(search) }
        }
    }

    /// "Today", "Yesterday", or the date. A relative formatter measures from
    /// midnight to now ("22 hours ago"), which is wrong for a day heading.
    static func title(for day: Date, calendar: Calendar = .current) -> String {
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    /// Records grouped by calendar day, newest day first.
    private var days: [(day: Date, records: [ScanRecord])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: filtered) { calendar.startOfDay(for: $0.date) }
        return grouped.keys.sorted(by: >).map { ($0, grouped[$0] ?? []) }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(days, id: \.day) { day in
                    Section(Self.title(for: day.day)) {
                        ForEach(day.records) { record in
                            NavigationLink(value: record) {
                                HistoryRow(record: record)
                            }
                            .swipeActions {
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    context.delete(record)
                                    try? context.save()
                                }
                            }
                        }
                    }
                }
            }
            .themedListBackground()
            .navigationTitle("History")
            .navigationDestination(for: ScanRecord.self) { record in
                HistoryDetailView(record: record)
            }
            .searchable(text: $search, prompt: "Food or person")
            .toolbar {
                if !records.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Clear history", systemImage: "trash", role: .destructive) { confirmsClear = true }
                            // Attached to the button (not the list) so the
                            // question grows out of it as a bubble instead of
                            // appearing in the middle of the screen.
                            .confirmationDialog("Delete every saved scan?", isPresented: $confirmsClear,
                                                titleVisibility: .visible) {
                                Button("Delete all", role: .destructive, action: clearHistory)
                            }
                    }
                }
            }
            .overlay {
                if records.isEmpty {
                    ContentUnavailableView {
                        Label("No scans yet", systemImage: "clock.arrow.circlepath")
                    } description: {
                        Text(keepsHistory
                             ? "Foods you check appear here, so you can look back or check them again for someone else."
                             : "Scan history is turned off in Settings.")
                    }
                } else if filtered.isEmpty {
                    ContentUnavailableView.search(text: search)
                }
            }
        }
    }

    /// Deletes every saved scan.
    ///
    /// Each record is deleted through the context rather than with a batch
    /// `delete(model:)`: a batch delete goes straight to the store, so the
    /// list's `@Query` never heard about it and nothing appeared to happen.
    private func clearHistory() {
        withAnimation {
            for record in records {
                context.delete(record)
            }
            try? context.save()
        }
        search = ""
    }
}
