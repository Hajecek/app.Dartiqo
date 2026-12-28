import SwiftUI
import StoreKit

/// Kontakty a autor aplikace. Odhadnuté údaje jsou na jednom místě, ať se dají snadno opravit.
enum DartiqoAbout {
    static let supportEmail = "podpora@dartiqo.cz"
    static let website = URL(string: "https://dartiqo.cz")!
    static let websiteTitle = "dartiqo.cz"
    static let makerName = "Michal Hájek"

    static var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "verze \(short) (\(build))"
    }

    static var shortVersion: String {
        "verze \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")"
    }

    static var mailURL: URL {
        let subject = "Dartiqo – \(version)".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "mailto:\(supportEmail)?subject=\(subject)")!
    }
}

/// Spodek profilu: pomoc, hodnocení, verze a vzkaz od autora.
struct ProfileFooter: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionTitle("Máš s aplikací problém?")
            HStack(spacing: 12) {
                pill(symbol: "envelope.fill", title: "E-mail") { openURL(DartiqoAbout.mailURL) }
                pill(symbol: "globe", title: DartiqoAbout.websiteTitle) { openURL(DartiqoAbout.website) }
            }
            .padding(.horizontal, 20)

            HStack(spacing: 8) {
                Image(systemName: "heart.fill")
                    .foregroundStyle(Color(red: 1, green: 0.2, blue: 0.35))
                Text("LÍBÍ SE TI DARTIQO?")
            }
            .font(.system(size: 13, weight: .semibold))
            .kerning(1.2)
            .foregroundStyle(.white.opacity(0.42))
            .padding(.horizontal, 25)
            .padding(.top, 32)
            .padding(.bottom, 12)

            Button {
                requestReview()
            } label: {
                HStack(spacing: 0) {
                    Image(systemName: "quote.closing")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 54)
                        .padding(.trailing, 6)
                    Text("Ohodnoť aplikaci")
                        .font(.system(size: 17))
                        .foregroundStyle(.white)
                    Spacer(minLength: 12)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 26, height: 26)
                        .background(Color.white.opacity(0.12), in: Circle())
                        .padding(.trailing, 18)
                }
                .frame(height: 64)
                .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(FooterPressStyle())
            .padding(.horizontal, 20)

            HStack(alignment: .firstTextBaseline) {
                Text("DARTIQO")
                    .font(.system(size: 26, weight: .black).width(.expanded))
                    .kerning(-0.6)
                    .foregroundStyle(.white)
                Spacer()
                Text(DartiqoAbout.version)
                    .font(.system(size: 15))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(.horizontal, 20)
            .padding(.top, 56)
            .padding(.bottom, 18)

            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)
                .padding(.horizontal, 20)

            NavigationLink {
                MakersNoteView()
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "signature")
                        .font(.system(size: 20))
                        .foregroundStyle(.white.opacity(0.55))
                    Text("Slovo od autora")
                        .font(.system(size: 17))
                        .foregroundStyle(.white.opacity(0.55))
                    Spacer()
                    Image(systemName: "arrowtriangle.right.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .padding(.horizontal, 20)
                .frame(height: 64)
                .contentShape(Rectangle())
            }
            .buttonStyle(FooterPressStyle())

            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "quote.opening")
                    .font(.system(size: 44, weight: .black))
                    .foregroundStyle(.white.opacity(0.25))
                    .padding(.bottom, 8)
                Text("Postaveno s vášní pro lidi, kteří šipky milují")
                    .font(.system(size: 30, weight: .heavy).width(.expanded))
                    .kerning(-0.8)
                    .foregroundStyle(.white.opacity(0.3))
                    .fixedSize(horizontal: false, vertical: true)
                Text("Vyrobeno v Česku")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.25))
            }
            .padding(.horizontal, 20)
            .padding(.top, 40)
            .accessibilityElement(children: .combine)
        }
        .padding(.top, 36)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 13, weight: .semibold))
            .kerning(1.2)
            .foregroundStyle(.white.opacity(0.42))
            .padding(.horizontal, 25)
            .padding(.bottom, 12)
            .accessibilityAddTraits(.isHeader)
    }

    private func pill(symbol: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .semibold))
                Text(title)
                    .font(.system(size: 17))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(Color(white: 0.085), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(FooterPressStyle())
    }
}

private struct FooterPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(.easeOut(duration: configuration.isPressed ? 0.05 : 0.2), value: configuration.isPressed)
    }
}

/// Vzkaz od autora: černobílá fotka přes horní část, nadpis, text, podpis a hodnocení.
struct MakersNoteView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                portrait
                VStack(alignment: .leading, spacing: 0) {
                    Text("Slovo od autora")
                        .font(.system(size: 40, weight: .black).width(.expanded))
                        .kerning(-1.2)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text("Šipky mě baví hrát i stavět pro ně věci.")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.top, 16)
                    Text("Dartiqo vzniklo z obyčejné potřeby: chtěl jsem počítat zápasy rychle, bez papíru a bez zbytečností. Postupně přibyly statistiky, trénink, boti a hra s kamarády online, protože právě tohle mi u terče vždycky chybělo.")
                        .padding(.top, 18)
                    Text("Každý detail tady ladím tak, aby se ti hrálo co nejlíp. Když tě něco napadne nebo něco nefunguje, napiš mi. Každá zpráva pomáhá dělat Dartiqo lepším.")
                        .padding(.top, 14)
                    Text(DartiqoAbout.makerName)
                        .font(.custom("SnellRoundhand-Bold", size: 40))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(-6))
                        .padding(.top, 34)
                        .accessibilityHidden(true)
                    Text(DartiqoAbout.makerName)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.top, 8)
                    Button {
                        requestReview()
                    } label: {
                        Text("Ohodnotit v App Storu")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 58)
                            .background(Color.white, in: Capsule())
                    }
                    .buttonStyle(FooterPressStyle())
                    .padding(.top, 44)
                    Text(DartiqoAbout.shortVersion)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.4))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 16)
                }
                .font(.system(size: 17))
                .foregroundStyle(.white.opacity(0.55))
                .lineSpacing(6)
                .padding(.horizontal, 28)
                .padding(.top, -40)
                .padding(.bottom, 40)
            }
            .readableWidth()
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(edges: .top)
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .environment(\.colorScheme, .dark)
    }

    /// Černobílá fotka autora. Bez fotky tmavý přechod s iniciálami.
    private var portrait: some View {
        ZStack(alignment: .bottom) {
            if let photo = ProfilePhoto.image(store.profile?.photoJPEG) {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
                    .grayscale(1)
                    .contrast(1.1)
            } else {
                LinearGradient(colors: [Color(white: 0.25), .black], startPoint: .top, endPoint: .bottom)
            }
            LinearGradient(stops: [.init(color: .clear, location: 0.45), .init(color: .black, location: 1)], startPoint: .top, endPoint: .bottom)
        }
        .frame(height: 400)
        .frame(maxWidth: .infinity)
        .clipped()
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview {
    NavigationStack { MakersNoteView() }
        .dartiqoPreview()
}
#endif
