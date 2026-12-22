import Foundation
import Observation

/// Who a scan is for right now ("Who's eating?").
///
/// Foretaste isn't only for the saved household: you can leave someone out
/// tonight, add guests when hosting, or do a one-off quick check for a
/// friend. Guests are kept in memory only — their health details are never
/// saved — and are cleared when the app quits or the person taps Clear.
@Observable
@MainActor
final class TableSession {
    /// Household members left out of the current meal (by profile id).
    /// Stored as "left out" so new household members are included by default.
    var excludedMemberIDs: Set<String> = []
    /// Temporary people for this meal only.
    var guests: [PersonProfile] = []

    /// Everyone the next scan checks: included household members, then guests.
    func people(from household: [PersonProfile]) -> [PersonProfile] {
        household.filter { !excludedMemberIDs.contains($0.id) } + guests
    }

    func isIncluded(_ member: PersonProfile) -> Bool {
        !excludedMemberIDs.contains(member.id)
    }

    func setIncluded(_ isIncluded: Bool, _ member: PersonProfile) {
        if isIncluded { excludedMemberIDs.remove(member.id) } else { excludedMemberIDs.insert(member.id) }
    }

    /// True when the table differs from "the whole household".
    var isCustom: Bool { !excludedMemberIDs.isEmpty || !guests.isEmpty }

    func addOrUpdate(_ guest: PersonProfile) {
        if let index = guests.firstIndex(where: { $0.id == guest.id }) {
            guests[index] = guest
        } else {
            guests.append(guest)
        }
    }

    func remove(_ guest: PersonProfile) {
        guests.removeAll { $0.id == guest.id }
    }

    /// Back to the whole household, no guests.
    func reset() {
        excludedMemberIDs = []
        guests = []
    }

    /// A one-off check for someone who isn't in the household: just them.
    func startQuickCheck(for profile: PersonProfile, household: [PersonProfile]) {
        excludedMemberIDs = Set(household.map(\.id))
        guests = [profile]
    }

    /// A short description for the scan screen, e.g. "Maya, Dad and 2 guests".
    func summary(household: [PersonProfile]) -> String {
        let members = household.filter(isIncluded).map(\.name)
        var parts = members
        switch guests.count {
        case 0: break
        case 1: parts.append(guests[0].name)
        default: parts.append("\(guests.count) guests")
        }
        return parts.isEmpty ? "No one selected" : parts.formatted(.list(type: .and))
    }
}
