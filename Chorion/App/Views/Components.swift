import SwiftUI

struct ChorionButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, tertiary }
    var kind: Kind = .primary

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(kind == .tertiary ? .medium : .semibold))
            .frame(maxWidth: .infinity)
            .frame(height: kind == .tertiary ? 44 : 56)
            .foregroundStyle(kind == .primary ? Color.black : kind == .secondary ? Palette.t1 : Palette.t2)
            .background(
                RoundedRectangle(cornerRadius: Palette.buttonRadius, style: .continuous)
                    .fill(kind == .primary ? Palette.t1 : kind == .secondary ? Palette.card2 : .clear)
            )
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == ChorionButtonStyle {
    static var primary: ChorionButtonStyle { .init(kind: .primary) }
    static var secondary: ChorionButtonStyle { .init(kind: .secondary) }
    static var tertiary: ChorionButtonStyle { .init(kind: .tertiary) }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: Palette.cardRadius, style: .continuous))
    }
}

/// Inset grouped list: one card, hairlines between rows.
struct InsetGroup<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) {
            _VariadicView.Tree(Divided()) { content }
        }
        .background(Palette.card, in: RoundedRectangle(cornerRadius: Palette.cardRadius, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: Palette.cardRadius, style: .continuous))
    }

    private struct Divided: _VariadicView_MultiViewRoot {
        func body(children: _VariadicView.Children) -> some View {
            let last = children.last?.id
            ForEach(children) { child in
                child
                if child.id != last {
                    Rectangle().fill(Palette.separator).frame(height: 1).padding(.leading, 16)
                }
            }
        }
    }
}

struct Pill: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.caption.weight(.medium))
            .foregroundStyle(Palette.t2)
            .padding(.horizontal, 8).padding(.vertical, 2)
            .background(Palette.card2, in: Capsule())
    }
}

struct SectionHeader<Trailing: View>: View {
    var title: String
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.footnote).foregroundStyle(Palette.t2)
            Spacer()
            trailing
        }
        .padding(.horizontal, 4)
        .padding(.top, 26).padding(.bottom, 8)
    }
}

extension SectionHeader where Trailing == EmptyView {
    init(_ title: String) { self.init(title: title) { EmptyView() } }
}

struct LiveDot: View {
    var color: Color = Palette.good
    var pulsing = true
    @State private var on = false
    var body: some View {
        Circle().fill(color).frame(width: 8, height: 8)
            .background(
                Circle().fill(color.opacity(on || !pulsing ? 0 : 0.5))
                    .scaleEffect(on ? 2.6 : 1)
            )
            .onAppear {
                guard pulsing else { return }
                withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) { on = true }
            }
    }
}

/// Custom back button so the label says where you go ("Home", "Liste").
struct BackButton: ViewModifier {
    var title: String
    var action: () -> Void
    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: action) {
                        HStack(spacing: 2) {
                            Image(systemName: "chevron.left").fontWeight(.semibold)
                            Text(title)
                        }
                        .foregroundStyle(Palette.t2)
                    }
                }
            }
            .toolbarBackground(Palette.screen, for: .navigationBar)
    }
}

extension View {
    func backButton(_ title: String, action: @escaping () -> Void) -> some View {
        modifier(BackButton(title: title, action: action))
    }
}

/// Sheet to add a task (name + category).
struct AddHandgriffSheet: View {
    var onAdd: (String, Kategorie) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var kategorie: Kategorie = .putzen
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Neuer Handgriff").font(.headline)
            TextField("Name des Handgriffs", text: $name)
                .focused($focused)
                .submitLabel(.done)
                .onSubmit(save)
                .padding(.vertical, 12)
                .overlay(alignment: .bottom) { Rectangle().fill(Palette.separator).frame(height: 1) }
            HStack(spacing: 6) {
                ForEach(Kategorie.allCases) { k in
                    Button(k.rawValue) { kategorie = k }
                        .font(.subheadline)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .foregroundStyle(kategorie == k ? Color.black : Palette.t2)
                        .background(kategorie == k ? Palette.t1 : Palette.card2, in: Capsule())
                }
            }
            HStack(spacing: 10) {
                Button("Abbrechen") { dismiss() }.buttonStyle(.secondary)
                Button("Hinzufügen", action: save).buttonStyle(.primary)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(20)
        .presentationDetents([.height(280)])
        .presentationBackground(Palette.card)
        .onAppear { focused = true }
    }

    private func save() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        onAdd(name, kategorie)
        dismiss()
    }
}
