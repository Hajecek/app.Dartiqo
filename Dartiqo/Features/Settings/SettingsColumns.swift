import SwiftUI

/// Skupiny nastavení. Na iPhonu jdou pod sebou, ve velkém okně je vlevo jejich seznam.
nonisolated enum SettingsSection: String, CaseIterable, Identifiable, Sendable {
    case profile, general, personal, messages, privacy, safety, data, account

    var id: String { rawValue }

    var title: String {
        switch self {
        case .profile: "Profil"
        case .general: "Obecné"
        case .personal: "Přizpůsobení"
        case .messages: "Zprávy"
        case .privacy: "Soukromí"
        case .safety: "Bezpečí"
        case .data: "Data a nápověda"
        case .account: "Účet"
        }
    }

    var symbol: String {
        switch self {
        case .profile: "person.crop.circle"
        case .general: "gearshape.fill"
        case .personal: "slider.horizontal.3"
        case .messages: "bubble.left.and.bubble.right.fill"
        case .privacy: "lock.fill"
        case .safety: "checkmark.shield.fill"
        case .data: "questionmark.circle.fill"
        case .account: "person.badge.key.fill"
        }
    }

    /// Bezpečí patří k účtu, bez přihlášení by bylo prázdné.
    static func list(signedIn: Bool) -> [SettingsSection] {
        allCases.filter { signedIn || $0 != .safety }
    }
}

/// Položky, které mají vlastní stránku.
nonisolated enum SettingsPage: String, CaseIterable, Hashable, Sendable {
    case account, icon, calibration, commentator, socialPrivacy, standing, blocked, reports, rules, xp

    /// Nadpis nad pravou částí. Kalibrace, komentátor a ikona mají vlastní velký.
    @MainActor var title: String? {
        switch self {
        case .account: "Dartiqo účet"
        case .icon, .calibration, .commentator: nil
        case .socialPrivacy: "Soukromí na Social"
        case .standing: SafetyText.settingsStanding
        case .blocked: SafetyText.settingsBlocked
        case .reports: SafetyText.settingsReports
        case .rules: "Jak hrát"
        case .xp: "Za co dostávám XP"
        }
    }
}

/// Co je ve velkém okně otevřené.
nonisolated struct SettingsPlace: Equatable, Sendable {
    private(set) var section = SettingsSection.general
    private(set) var page: SettingsPage?

    mutating func select(_ section: SettingsSection) {
        self.section = section
        page = nil
    }

    mutating func open(_ page: SettingsPage) { self.page = page }

    mutating func back() { page = nil }

    /// Po odhlášení zmizí skupina, která byla vybraná.
    mutating func keep(in sections: [SettingsSection]) {
        if !sections.contains(section) { select(.general) }
    }
}

extension EnvironmentValues {
    /// Místo vedle seznamu, kde se položka nastavení otevře. `nil` = otevře se jako další obrazovka.
    @Entry var settingsPlace: Binding<SettingsPlace>?
}

/// Nastavení ve velkém okně: vlevo skupiny, vpravo vybraná skupina nebo otevřená položka.
/// Po zúžení okna zůstane otevřená položka sama a seznam se vrátí, až se zavře.
struct SettingsColumns<Content: View>: View {
    @Binding var place: SettingsPlace
    /// Na seznam skupin je vedle obsahu místo.
    var splits: Bool
    var sections: [SettingsSection]
    @ViewBuilder var content: (SettingsSection) -> Content

    var body: some View {
        HStack(spacing: 0) {
            if splits {
                SettingsSidebar(place: $place, sections: sections)
                    .frame(width: 320)
            }
            pane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var pane: some View {
        ZStack {
            if let page = place.page {
                page.view
                    .scrollContentBackground(.hidden)
                    .safeAreaInset(edge: .top, spacing: 0) { backBar(page.title) }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(place.section.title)
                            .font(.system(size: 34, weight: .black).width(.expanded))
                            .kerning(-1)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 22)
                            .padding(.top, 8)
                            .padding(.bottom, 20)
                            .accessibilityAddTraits(.isHeader)
                        content(place.section)
                    }
                    .padding(.bottom, 48)
                    .frame(maxWidth: 700)
                    .frame(maxWidth: .infinity)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .id(place.section)
            }
        }
        .environment(\.settingsPlace, $place)
    }

    private func backBar(_ title: String?) -> some View {
        HStack(spacing: 12) {
            Button { place.back() } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .bold))
                    Text(place.section.title)
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(height: 40)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: Capsule())
            .accessibilityLabel("Zpět na \(place.section.title)")
            Spacer(minLength: 0)
            if let title {
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .frame(maxWidth: 660)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.vertical, 6)
    }
}

/// Záře Social za položkami nastavení. Vedle seznamu by se na jeho hraně ostře uřízla, tam je pozadí černé.
struct SettingsPageGlow: View {
    @Environment(\.settingsPlace) private var place

    var body: some View {
        Group {
            if place == nil { SocialBackground() } else { Color.black }
        }
        .ignoresSafeArea()
    }
}

private struct SettingsSidebar: View {
    @EnvironmentObject private var store: AppStore
    @Binding var place: SettingsPlace
    var sections: [SettingsSection]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                Text("Nastavení")
                    .font(.system(size: 34, weight: .black).width(.expanded))
                    .kerning(-1)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 6)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                    .accessibilityAddTraits(.isHeader)
                ForEach(sections) { section in
                    row(section)
                }
            }
            .padding(.leading, 20)
            .padding(.trailing, 8)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
    }

    private func row(_ section: SettingsSection) -> some View {
        let selected = place.section == section
        return Button {
            store.selectionHaptic()
            place.select(section)
        } label: {
            HStack(spacing: 12) {
                if section == .profile {
                    ProfileBadge(size: 44)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(store.profile?.name ?? "Hráč")
                            .font(.system(size: 17, weight: .bold))
                            .lineLimit(1)
                        Text("Fotka a jméno")
                            .font(.system(size: 13))
                            .opacity(0.6)
                    }
                } else {
                    Image(systemName: section.symbol)
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 32)
                        .accessibilityHidden(true)
                    Text(section.title)
                        .font(.system(size: 17, weight: selected ? .semibold : .regular))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(selected ? Color.black : .white)
            .padding(.horizontal, 12)
            .frame(height: section == .profile ? 68 : 50)
            .background(selected ? Theme.brand : .clear, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
