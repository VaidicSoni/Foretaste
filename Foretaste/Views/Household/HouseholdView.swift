import SwiftData
import SwiftUI

/// The people Foretaste checks food for (up to four).
struct HouseholdView: View {
    static let maximumPeople = 4

    @Environment(AppModel.self) private var app
    @Environment(\.modelContext) private var context
    @Query(sort: \Person.sortIndex) private var people: [Person]

    @State private var editing: Person?
    @State private var confirmsDemo = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(people) { person in
                        Button {
                            editing = person
                        } label: {
                            PersonRow(person: person, graph: app.graph)
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete(perform: delete)
                    .onMove(perform: move)
                } footer: {
                    Text("Profiles stay on this device. Up to \(Self.maximumPeople) people.")
                }

                Section {
                    Button("Load the demo family", systemImage: "person.3") { confirmsDemo = true }
                }
            }
            .themedListBackground()
            .navigationTitle("Household")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add person", systemImage: "plus") { add() }
                        .disabled(people.count >= Self.maximumPeople)
                }
                if !people.isEmpty {
                    ToolbarItem(placement: .topBarLeading) { EditButton() }
                }
            }
            .overlay {
                if people.isEmpty {
                    ContentUnavailableView {
                        Label("No one yet", systemImage: "person.2")
                    } description: {
                        Text("Add the people you shop and cook for.")
                    } actions: {
                        Button { add() } label: { Text("Add person").foregroundStyle(Color.onAccent) }
                            .buttonStyle(.glassProminent)
                    }
                }
            }
            .sheet(item: $editing) { person in
                NavigationStack { PersonEditorView(person: person) }
            }
            .confirmationDialog("Replace your household with the demo family?", isPresented: $confirmsDemo, titleVisibility: .visible) {
                Button("Replace", role: .destructive) { try? app.demoHousehold.install(into: context) }
            }
        }
    }

    private func add() {
        let person = Person(name: "", sortIndex: (people.last?.sortIndex ?? -1) + 1)
        context.insert(person)
        editing = person
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets { context.delete(people[index]) }
    }

    private func move(from source: IndexSet, to destination: Int) {
        var ordered = people
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, person) in ordered.enumerated() { person.sortIndex = index }
    }
}
