import Testing
@testable import Foretaste

@Suite("Who's eating")
@MainActor
struct TableSessionTests {
    let maya = PersonProfile(id: "maya", name: "Maya", allergies: [AllergyEntry(conceptID: "peanut", severity: .severe)])
    let dad = PersonProfile(id: "dad", name: "Dad", medications: ["warfarin"])
    let guest = PersonProfile(id: "g1", name: "Sam", diets: ["vegan"])

    @Test func defaultsToWholeHousehold() {
        let table = TableSession()
        #expect(table.people(from: [maya, dad]).map(\.id) == ["maya", "dad"])
        #expect(!table.isCustom)
        #expect(table.summary(household: [maya, dad]) == "Maya and Dad")
    }

    @Test func leavingSomeoneOutAndAddingGuests() {
        let table = TableSession()
        table.setIncluded(false, dad)
        table.addOrUpdate(guest)
        #expect(table.people(from: [maya, dad]).map(\.id) == ["maya", "g1"])
        #expect(table.isCustom)
        #expect(table.summary(household: [maya, dad]) == "Maya and Sam")
    }

    @Test func newHouseholdMembersAreIncludedByDefault() {
        let table = TableSession()
        table.setIncluded(false, dad)
        let newcomer = PersonProfile(id: "new", name: "Ana")
        #expect(table.people(from: [maya, dad, newcomer]).map(\.id) == ["maya", "new"])
    }

    @Test func quickCheckIsOnlyThatPerson() {
        let table = TableSession()
        table.startQuickCheck(for: guest, household: [maya, dad])
        #expect(table.people(from: [maya, dad]).map(\.id) == ["g1"])
        table.reset()
        #expect(table.people(from: [maya, dad]).count == 2)
    }

    @Test func editingAGuestReplacesIt() {
        let table = TableSession()
        table.addOrUpdate(guest)
        var renamed = guest
        renamed.name = "Samira"
        table.addOrUpdate(renamed)
        #expect(table.guests.map(\.name) == ["Samira"])
    }
}
