import SwiftData
import SwiftUI

// The pieces every machine list shares (machine updates 04, D102): the search field on top, a group's header, the line
// when a search finds nothing, and what that search's text fills in New Machine. The grouping and the search
// themselves are `MachineList` (Domain).

/// The search field over a machine list, as a list row (Add Exercise → Machines, the Equipment sheet, the gym page).
struct MachineSearchRow: View {
    @Binding var text: String

    var body: some View {
        MachineSearchField(text: $text)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
    }
}

/// The field itself (a template's Machines tab, which is not a list).
struct MachineSearchField: View {
    @Binding var text: String

    var body: some View {
        SearchFieldView(text: $text, prompt: "Search machines", identifier: "machineSearch")
    }
}

/// A group's header in a sheet's list: its title, with the body part's colour as the Exercises tab shows it.
struct MachineGroupLabel: View {
    var group: MachineGroup

    var body: some View {
        LookSectionLabel(title: group.title, family: group.family)
            .accessibilityIdentifier("machineGroup.\(group.title)")
    }
}

/// A search that found none of this gym's machines. Add Machine… (above) then opens with the typed text (D102).
struct MachineNoMatchText: View {
    var query: String
    @Environment(\.look) private var look

    var body: some View {
        Text("No machines match “\(query.trimmingCharacters(in: .whitespacesAndNewlines))”")
            .font(look.font.footnote)
            .foregroundStyle(look.textSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .accessibilityIdentifier("machineNoMatch")
    }
}

/// What New Machine opens with after a search that found nothing: the Exercise or the Model, or nothing.
struct MachineFormPrefill: Identifiable, Equatable {
    var exercise: String?
    var model: String?
    var id: String { "\(exercise ?? "")|\(model ?? "")" }

    static let empty = MachineFormPrefill()

    /// `query` when the list it was typed over shows nothing (else no prefill: the text only narrowed a list). Reads
    /// the catalog's makers once, on the tap — never per row or per keystroke.
    static func make(query: String, foundNothing: Bool, exerciseKnown: Bool, in context: ModelContext) -> MachineFormPrefill {
        guard foundNothing, !MachineSearch.words(query).isEmpty else { return .empty }
        // A catalog that cannot be read fills nothing (rather than taking a maker's name for an exercise).
        guard let catalog = try? context.fetch(FetchDescriptor<EquipmentModel>(predicate: #Predicate { $0.isSeeded }))
        else { return .empty }
        let makers = catalog.map(\.manufacturer)
        switch MachineList.prefill(for: query, manufacturers: makers.sorted(), exerciseKnown: exerciseKnown) {
        case .model(let maker): return MachineFormPrefill(model: maker)
        case .exercise(let name): return MachineFormPrefill(exercise: name)
        case .none: return .empty
        }
    }
}
