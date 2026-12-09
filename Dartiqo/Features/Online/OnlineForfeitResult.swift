import SwiftUI

/// Konec zápasu, který soupeř vzdal: výhra pro toho, kdo zůstal u terče.
/// Stejná rodina jako výsledek po výpadku spojení, jen místo přerušené linky bílá vlajka.
struct OnlineForfeitResult: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject var session: OnlineSession
    var match: OnlineMatch
    var onClose: () -> Void

    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var tint: Color { Theme.positive }
    private var opponent: OnlinePlayer? { match.players.first { !$0.you } }
    private var opponentName: String { opponent?.name ?? "Soupeř" }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            RadialGradient(colors: [tint.opacity(0.26), .clear], center: .init(x: 0.5, y: 0.45), startRadius: 8, endRadius: 420)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 0) {
                        players
                            .padding(.horizontal, 28)
                            .padding(.top, 36)

                        Text("Výhra")
                            .font(.system(size: 64, weight: .black).width(.expanded))
                            .kerning(-2.4)
                            .foregroundStyle(.white)
                            .shadow(color: tint.opacity(0.55), radius: 24)
                            .scaleEffect(appeared ? 1 : 0.85)
                            .opacity(appeared ? 1 : 0)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.top, 30)
                        Text("\(opponentName) zápas vzdal a odešel. Výhra je tvoje.")
                            .font(.system(size: 16))
                            .foregroundStyle(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 28)
                            .padding(.top, 8)

                        if let change = match.leagueChange {
                            OnlineDropResult.league(change)
                                .padding(.horizontal, 20)
                                .padding(.top, 28)
                        }
                    }
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
                .defaultScrollAnchor(.center, for: .alignment)

                Button(action: onClose) {
                    Text("Zpět do lobby")
                        .font(.system(size: 18, weight: .bold).width(.expanded))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(Theme.brand, in: Capsule())
                }
                .buttonStyle(OnlinePressScale())
                .frame(maxWidth: 520)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
        }
        .preferredColorScheme(.dark)
        .sensoryFeedback(.success, trigger: appeared) { _, now in now }
        .onAppear {
            withAnimation(.spring(duration: 0.6, bounce: 0.3).delay(0.1)) { appeared = true }
        }
    }

    /// Ty v plných barvách se zeleným kroužkem, soupeř zešedlý s vlajkou. Mezi vámi vlajka, která dopadne.
    private var players: some View {
        let you = OnlineDropResult.node(for: match.you, session: session)
        let rival = OnlineDropResult.node(for: opponent, session: session)
        return HStack(alignment: .top, spacing: 0) {
            person(you, photo: store.profile?.photoJPEG ?? you.photo, active: true)
            Spacer(minLength: 12)
            ZStack {
                Circle().fill(Color.white.opacity(0.06))
                Image(systemName: "flag.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .rotationEffect(.degrees(appeared || reduceMotion ? 0 : -35), anchor: .bottomLeading)
            }
            .frame(width: 56, height: 56)
            .padding(.top, 14)
            .accessibilityHidden(true)
            Spacer(minLength: 12)
            person(rival, photo: rival.photo, active: false)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ty proti \(rival.fullName). \(rival.fullName) vzdal.")
    }

    private func person(_ node: ConnectionBridge.Node, photo: Data?, active: Bool) -> some View {
        VStack(spacing: 10) {
            Avatar(name: node.fullName, size: 84, photo: photo)
                .saturation(active ? 1 : 0)
                .opacity(active ? 1 : 0.45)
                .overlay {
                    if active {
                        Circle().strokeBorder(tint, lineWidth: 3)
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    if !active {
                        Image(systemName: "flag.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Color(white: 0.16), in: Circle())
                            .overlay(Circle().strokeBorder(Color.black, lineWidth: 2))
                            .offset(x: 4, y: 4)
                    }
                }
            Text(node.name)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white.opacity(active ? 0.9 : 0.5))
                .lineLimit(1)
        }
        .frame(width: 100)
    }
}
