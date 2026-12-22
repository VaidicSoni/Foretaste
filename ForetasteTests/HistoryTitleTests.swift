import Foundation
import Testing
@testable import Foretaste

@Suite("History day headings")
@MainActor
struct HistoryTitleTests {
    @Test func todayAndYesterdayAreNamed() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        #expect(HistoryView.title(for: today) == "Today")
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        #expect(HistoryView.title(for: yesterday) == "Yesterday")
    }

    @Test func olderDaysShowTheDate() {
        let calendar = Calendar.current
        let old = calendar.date(byAdding: .day, value: -10, to: calendar.startOfDay(for: .now)) ?? .now
        let title = HistoryView.title(for: old)
        #expect(title != "Today" && title != "Yesterday")
        #expect(!title.localizedCaseInsensitiveContains("ago"))
    }
}
