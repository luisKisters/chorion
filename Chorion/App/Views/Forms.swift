import SwiftUI

/// The name is the title of the form. The keyboard is open at once.
private struct NameField: View {
    var placeholder: String
    @Binding var name: String
    var submit: () -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            TextField(placeholder, text: $name, prompt: Text(placeholder).foregroundStyle(Palette.placeholder), axis: .vertical)
                .font(.largeTitle.bold())
                .tint(Palette.mint)
                .lineLimit(1...3)
                .focused($focused)
                .submitLabel(.done)
                .onChange(of: name) { _, new in
                    // A vertical field gets a line break from "Fertig".
                    if new.contains("\n") { name = new.replacingOccurrences(of: "\n", with: ""); submit() }
                }
                .frame(minHeight: Layout.circle, alignment: .leading)
            CircleButton("Schließen", "xmark") { dismiss() }
        }
        .onAppear { focused = true }
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

struct ChoreForm: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var listID: UUID?
    private let chore: Chore?

    init(chore: Chore?, listID: UUID?) {
        self.chore = chore
        _name = State(initialValue: chore?.name ?? "")
        _listID = State(initialValue: listID)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            NameField(placeholder: "Neue Aufgabe", name: $name, submit: save)
            Menu {
                Picker("Liste", selection: $listID) {
                    ForEach(store.lists) { Label($0.name, systemImage: $0.icon).tag(Optional($0.id)) }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: store.list(listID)?.icon ?? "checklist").font(.subheadline)
                    Text(store.list(listID)?.name ?? "Liste wählen").lineLimit(1)
                    Image(systemName: "chevron.down").font(.caption2.weight(.semibold))
                }
                .foregroundStyle(Palette.fg2)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .padding(.bottom, 12)
            Button(chore == nil ? "Hinzufügen" : "Sichern", action: save)
                .buttonStyle(.wide)
                .disabled(name.trimmed.isEmpty || listID == nil)
        }
        .fittedSheet()
    }

    private func save() {
        guard !name.trimmed.isEmpty, let listID else { return }
        var c = chore ?? Chore(name: "", listID: listID)
        c.name = name.trimmed; c.listID = listID
        withAnimation { store.save(chore: c) }
        dismiss()
    }
}

struct ListForm: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var draft: ChoreList
    private let isNew: Bool

    init(list: ChoreList?) {
        isNew = list == nil
        _draft = State(initialValue: list ?? ChoreList(name: "", icon: "bed.double.fill"))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            NameField(placeholder: "Neue Liste", name: $draft.name, submit: save)
            HStack(spacing: 0) {
                ForEach(ChoreList.icons, id: \.self) { i in
                    if i != ChoreList.icons.first { Spacer(minLength: 4) }
                    CircleButton(ChoreList.iconNames[i] ?? "Symbol", i, fill: draft.icon == i ? Palette.fg : Palette.raise, ink: draft.icon == i ? .black : Palette.fg) { draft.icon = i }
                        .accessibilityAddTraits(draft.icon == i ? .isSelected : [])
                }
            }
            Toggle(isOn: $draft.temporary) {
                Text("Temporär")
                Text("Verschwindet, wenn alles erledigt ist").font(.subheadline).foregroundStyle(Palette.fg2)
            }
            .tint(Palette.mint)
            .padding(.horizontal, Layout.pad).padding(.vertical, 10)
            .background(Palette.raise, in: RoundedRectangle(cornerRadius: Layout.radius, style: .continuous))
            Button(isNew ? "Liste anlegen" : "Sichern", action: save)
                .buttonStyle(.wide)
                .disabled(draft.name.trimmed.isEmpty)
        }
        .fittedSheet()
    }

    private func save() {
        guard !draft.name.trimmed.isEmpty else { return }
        draft.name = draft.name.trimmed
        let id = store.save(list: draft)
        dismiss()
        if isNew { router.tab = .lists; router.path = [id] }
    }
}
