import SwiftUI

/// Záložky sociální sítě Dartiqo. Zatím jen kostra, obsah přijde postupně.
enum SocialTab: String, CaseIterable, Identifiable, Hashable {
    case feed, discover, messages, profile

    var id: Self { self }

    var title: String {
        switch self {
        case .feed: "Novinky"
        case .discover: "Hráči"
        case .messages: "Zprávy"
        case .profile: "Profil"
        }
    }

    var icon: String {
        switch self {
        case .feed: "house.fill"
        case .discover: "person.2.fill"
        case .messages: "bubble.left.and.bubble.right.fill"
        case .profile: "person.crop.circle.fill"
        }
    }

    var subtitle: String {
        switch self {
        case .feed: "Tady uvidíš zápasy, rekordy a novinky svých kamarádů."
        case .discover: "Najdi hráče ze svého okolí a z celého světa."
        case .messages: "Domluv si zápas nebo pošli gratulaci po výhře."
        case .profile: "Tvůj veřejný profil, jak ho uvidí ostatní."
        }
    }
}

/// Kořen sociální sítě Dartiqo: vlastní spodní menu, každá záložka má svůj navigační zásobník.
struct SocialRootView: View {
    @State private var tab: SocialTab = .feed

    var body: some View {
        TabView(selection: $tab) {
            ForEach(SocialTab.allCases) { item in
                Tab(item.title, systemImage: item.icon, value: item) {
                    NavigationStack { SocialHomeView(tab: item) }
                }
            }
        }
        .tint(Theme.brand)
        .preferredColorScheme(.dark)
    }
}

/// Domovská obrazovka záložky: hlavička se stupnicí jako na Dartiqo a text uprostřed.
/// Potažením dolů se obnoví stejně jako na Dartiqo: kapka vyteče z Dynamic Islandu.
struct SocialHomeView: View {
    @EnvironmentObject private var store: AppStore
    var tab: SocialTab

    var body: some View {
        GeometryReader { geo in
            let top = geo.safeAreaInsets.top
            ScrollView {
                VStack(spacing: 0) {
                    header
                        // Hlavička sedí na stejném místě jako datum na Dartiqo.
                        .padding(.top, Self.headerTop)
                    Spacer(minLength: 40)
                    placeholder
                    Spacer(minLength: 40)
                }
                // Obsah vyplní celou obrazovku, text tak zůstane uprostřed.
                .frame(maxWidth: .infinity, minHeight: geo.size.height - Self.headerTop)
                // Barva značky jede se scrollem a sahá až pod lištu a stavový řádek.
                // Nad displej přesahuje žlutou stejně jako na Dartiqo, ať při potažení dolů
                // navazuje na žlutou za obsahem a mezi nimi nevykoukne černá.
                .background(alignment: .top) {
                    let overhang = max(HomeHeroBackground.overhang, top)
                    VStack(spacing: 0) {
                        Theme.brand.frame(height: overhang - top)
                        SocialBackground()
                            .frame(height: geo.size.height + top)
                    }
                    .offset(y: -overhang)
                }
            }
            .scrollIndicators(.hidden)
            .scrollEdgeEffectHidden(true, for: .top)
            .islandRefresh {
                await DartiqoAccount.shared.refresh(into: store)
            }
            .background(Color.black.ignoresSafeArea())
        }
        // Lišta jen s logem a tlačítkem zpět na stejném místě jako na Dartiqo, bez pozadí a bez názvu.
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                // Logo Dartiqo jako na domovské obrazovce: D se zapíchnutou šipkou.
                Image("LogoD")
                    .resizable()
                    .scaledToFit()
                    .overlay {
                        Image("LogoDart")
                            .resizable()
                            .scaledToFit()
                            .blendMode(.destinationOut)
                    }
                    .compositingGroup()
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
                    .accessibilityHidden(true)
            }
            .sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .topBarLeading) {
                SocialSwitchButton(side: .social)
            }
            .sharedBackgroundVisibility(.hidden)
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private var header: some View {
        ZStack {
            HomeTicks()
                .frame(height: 60)
                // Čárky ke krajům plynule zmizí, ať je neusekne okraj displeje.
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black, location: 0.3),
                            .init(color: .black, location: 0.7),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
            VStack(spacing: 3) {
                Text("DARTIQO")
                    .font(.system(size: 12, weight: .semibold))
                    .kerning(1)
                    .foregroundStyle(.white.opacity(0.55))
                Text("Social")
                    .font(.system(size: 18, weight: .bold).width(.expanded))
                    .kerning(-0.6)
                    .foregroundStyle(.white)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var placeholder: some View {
        VStack(spacing: 14) {
            Image(systemName: tab.icon)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .accessibilityHidden(true)
            Text(tab.title)
                .font(.system(size: 34, weight: .black).width(.expanded))
                .kerning(-1.2)
                .foregroundStyle(ProfileChrome.gradient)
            Text(tab.subtitle)
                .font(.system(size: 16, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
                .padding(.horizontal, 40)
            Text("Brzy")
                .font(.system(size: 12, weight: .bold))
                .kerning(1.2)
                .textCase(.uppercase)
                .foregroundStyle(.black)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Theme.brand, in: Capsule())
                .padding(.top, 6)
        }
    }

    /// Odsazení hlavičky pod lištou, stejné jako datum na Dartiqo.
    private static let headerTop: CGFloat = 2
}

/// Teplé světlo značky shora: žlutá pod stavovým řádkem přejde přes jantar a spálenou oranžovou do černé.
/// Oranžová končí kousek pod hlavičkou Social, níž už je čistá černá.
/// Barvy jdou přes odstín, ne přes průhlednost, takže přechod nezešedne do olivové.
private struct SocialBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            Color.black
            LinearGradient(
                stops: [
                    .init(color: Theme.brand, location: 0),
                    .init(color: Color(red: 1, green: 0.78, blue: 0.0), location: 0.05),
                    .init(color: Color(red: 0.82, green: 0.45, blue: 0.0), location: 0.12),
                    .init(color: Color(red: 0.38, green: 0.17, blue: 0.0), location: 0.19),
                    .init(color: Color(red: 0.11, green: 0.045, blue: 0.0), location: 0.25),
                    .init(color: .black, location: 0.31)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            // Měkká záře za názvem, ať hlavička svítí jako ciferník.
            Circle()
                .fill(Color(red: 1, green: 0.62, blue: 0.0).opacity(0.3))
                .frame(width: 260, height: 220)
                .blur(radius: 60)
                .offset(y: 30)
        }
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview {
    SocialRootView()
        .environment(SocialSwitch())
        .environmentObject(AppStore())
}
#endif
