import SwiftUI

/// Křížek v rohu náhledu přílohy.
struct SocialComposerRemoveButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(.black.opacity(0.7), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.2)))
        }
        .padding(10)
        .accessibilityLabel("Odebrat přílohu")
    }
}

/// Výběr zespodu (Moments, zápasy): navigace s titulkem a Zavřít.
struct SocialComposerPickerSheet<Content: View>: View {
    let title: String
    let onClose: () -> Void
    /// Výběr s bohatým detailem (zápas, úspěch) se otevírá rovnou přes celou výšku.
    var detents: Set<PresentationDetent> = [.medium, .large]
    @ViewBuilder var content: Content

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    content
                }
                .padding(16)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark", action: onClose)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents(detents)
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(white: 0.06))
    }
}

/// Prázdný výběr: krátká věta, co dělat.
struct SocialComposerEmptyHint: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(.white.opacity(0.55))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(SocialCardBackground())
    }
}

/// Velká dlaždice ve formuláři, dokud v něm nic není (např. „Vybrat zápas“).
struct SocialComposerAddTile: View {
    let icon: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .frame(width: 40, height: 40)
                    .background(Theme.brand.opacity(0.14), in: Circle())
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(SocialCardBackground())
        }
        .buttonStyle(SocialTileStyle())
    }
}

/// Lehké zmáčknutí dlaždice: zmenší se a ztmavne, ať je klepnutí cítit.
struct SocialTileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Uložit, nebo zahodit rozepsaný příspěvek.
struct SocialComposerCloseDialog: ViewModifier {
    let shown: Bool
    @Binding var isPresented: Bool
    let note: String?
    let save: () -> Void
    let discard: () -> Void

    func body(content: Content) -> some View {
        if shown {
            // Zahodit u konceptu zahodí jen změny, uložený koncept zůstane.
            content.confirmationDialog("Uložit rozepsaný příspěvek?", isPresented: $isPresented, titleVisibility: .visible) {
                Button("Uložit koncept", action: save)
                Button("Zahodit", role: .destructive, action: discard)
                Button("Pokračovat", role: .cancel) {}
            } message: {
                if let note { Text(note) }
            }
        } else {
            content
        }
    }
}

/// Composer: na iPhonu další obrazovka, na iPadu list nad oknem. Vedle seznamu by ho zahodilo jedno
/// klepnutí na jiný příspěvek nebo záložku, i s přílohami. Zavírá se svým tlačítkem, které se ptá na koncept.
private struct SocialComposerPresentation<Item: Hashable & Identifiable, Composer: View>: ViewModifier {
    @Binding var item: Item?
    @ViewBuilder var composer: (Item) -> Composer

    func body(content: Content) -> some View {
        if WideLayout.usesColumns {
            content.steadySheet(item: $item) { item in
                NavigationStack { composer(item) }
                    .presentationSizing(.page)
                    .interactiveDismissDisabled()
                    .safetyHost()
            }
        } else {
            content.navigationDestination(item: $item, destination: composer)
        }
    }
}

extension View {
    func socialComposer<Item: Hashable & Identifiable>(item: Binding<Item?>, @ViewBuilder composer: @escaping (Item) -> some View) -> some View {
        modifier(SocialComposerPresentation(item: item, composer: composer))
    }
}
