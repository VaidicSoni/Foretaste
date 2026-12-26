import SwiftData
import SwiftUI

/// "Who's eating?": choose household members for this meal, add guests, or
/// start a quick check for someone else.
struct WhosEatingView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Person.sortIndex) private var people: [Person]

    @State private var editingGuest: PersonProfile?
    @State private var addsGuest = false
    @State private var startsQuickCheck = false

    private var household: [PersonProfile] { people.map(\.profile) }
    private var table: TableSession { app.table }

    var body: some View {
        NavigationStack {
            List {
                if !household.isEmpty {
                    Section {
                        ForEach(household) { member in
                            Toggle(isOn: Binding(
                                get: { table.isIncluded(member) },
                                set: { table.setIncluded($0, member) }
                            )) {
                                ProfileRowLabel(profile: member, graph: app.graph)
                            }
                        }
                    } header: {
                        Text("Household")
                    } footer: {
                        Text("Turn someone off if they're not eating this time.")
                    }
                }

                Section {
                    ForEach(table.guests) { guest in
                        HStack {
                            Button {
                                editingGuest = guest
                            } label: {
                                ProfileRowLabel(profile: guest, graph: app.graph, badge: "Guest")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            // A visible button, not only a swipe, so everyone can find it.
                            Button(role: .destructive) {
                                withAnimation { table.remove(guest) }
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(.red)
                                    .frame(minWidth: 44, minHeight: 44)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("Remove \(guest.name)")
                        }
                        .swipeActions {
                            Button("Remove", systemImage: "trash", role: .destructive) { table.remove(guest) }
                        }
                        .accessibilityAction(named: "Remove guest") { table.remove(guest) }
                    }
                    Button("Add a guest", systemImage: "person.badge.plus") { addsGuest = true }
                } header: {
                    Text("Guests")
                } footer: {
                    Text("Hosting? Add guests' allergies and diets. Guests are never saved and are forgotten when Foretaste closes.")
                }

                Section {
                    Button {
                        startsQuickCheck = true
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Quick check for someone else")
                                Text("Check one person's needs without adding them to your household.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "bolt.fill")
                        }
                    }
                }

                if table.isCustom {
                    Section {
                        Button("Everyone at home, no guests", systemImage: "arrow.counterclockwise") {
                            withAnimation { table.reset() }
                        }
                    }
                }
            }
            .themedListBackground()
            .navigationTitle("Who's eating?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", role: .confirm) { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                Text("Checking for \(table.summary(household: household))")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .glassEffect()
                    .padding(.bottom, 8)
                    .contentTransition(.numericText())
                    .animation(.smooth, value: table.summary(household: household))
            }
            .sheet(isPresented: $addsGuest) {
                GuestEditorView(purpose: .guest) { table.addOrUpdate($0) }
            }
            .sheet(item: $editingGuest) { guest in
                GuestEditorView(purpose: .guest, profile: guest) { table.addOrUpdate($0) }
            }
            .sheet(isPresented: $startsQuickCheck) {
                GuestEditorView(purpose: .quickCheck) { profile in
                    table.startQuickCheck(for: profile, household: household)
                    dismiss()
                }
            }
        }
    }
}
