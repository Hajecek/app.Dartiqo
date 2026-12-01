import SwiftUI
import UIKit

/// Varianty ikony aplikace. `iconName` je název alternativní ikony v katalogu, `nil` je výchozí ikona.
struct DartiqoIcon: Identifiable, Equatable {
    var id: String
    var title: String
    var detail: String
    var iconName: String?

    var preview: String { "IconPreview-\(id)" }

    static let all: [DartiqoIcon] = [
        DartiqoIcon(id: "Default", title: "Klasik", detail: "Žlutá jako křída na tabuli. S tou Dartiqo začalo.", iconName: nil),
        DartiqoIcon(id: "Night", title: "Noc", detail: "Žluté D na černé. Pro hraní po setmění.", iconName: "AppIcon-Night"),
        DartiqoIcon(id: "Ember", title: "Žár", detail: "Rozžhavená červená, jako po sto osmdesátce.", iconName: "AppIcon-Ember"),
        DartiqoIcon(id: "Chrome", title: "Chrom", detail: "Leštěný kov hrotu šipky.", iconName: "AppIcon-Chrome"),
        DartiqoIcon(id: "Gold", title: "Zlato", detail: "Pro ty, kdo jdou po trofeji.", iconName: "AppIcon-Gold"),
        DartiqoIcon(id: "Ocean", title: "Oceán", detail: "Klidná modř před rozhodujícím legem.", iconName: "AppIcon-Ocean"),
        DartiqoIcon(id: "Mint", title: "Máta", detail: "Svěží zelená jako sukno pod terčem.", iconName: "AppIcon-Mint"),
        DartiqoIcon(id: "Violet", title: "Fialka", detail: "Fialová záře turnajových světel.", iconName: "AppIcon-Violet"),
        DartiqoIcon(id: "Chalk", title: "Křída", detail: "Čistá bílá, černé D.", iconName: "AppIcon-Chalk"),
        DartiqoIcon(id: "Shadow", title: "Stín", detail: "Bílé D v temném přítmí.", iconName: "AppIcon-Shadow")
    ]

    @MainActor
    static var current: DartiqoIcon {
        let name = UIApplication.shared.alternateIconName
        return all.first { $0.iconName == name } ?? all[0]
    }
}

/// Výběr ikony: telefon s velkou ikonou, listování do stran, tečky, název a popis.
struct AppIconPicker: View {
    @EnvironmentObject private var store: AppStore
    @State private var selection = DartiqoIcon.current.id
    @State private var current = DartiqoIcon.current.id
    @State private var applying = false
    @State private var error: String?

    private var icons: [DartiqoIcon] { DartiqoIcon.all }
    private var selected: DartiqoIcon { icons.first { $0.id == selection } ?? icons[0] }

    /// Rozložení podle předlohy, v bodech na obrazovce vysoké 874 bodů. Na jiných výškách se škáluje.
    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let k = size.height / 874
            ZStack(alignment: .topLeading) {
                PhoneBody(size: size)
                IconCarousel(icons: icons, selection: $selection, size: size)
                    // Ikony jsou jen na displeji telefonu, vlevo za rámem mizí.
                    .mask(
                        LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .clear, location: 0.3), .init(color: .black, location: 0.36)], startPoint: .leading, endPoint: .trailing)
                    )
                    .position(x: size.width / 2, y: 322 * k)
                dots
                    .position(x: size.width / 2, y: 593 * k)
                VStack(spacing: 0) {
                    Text(selected.title)
                        .font(.system(size: 38, weight: .black).width(.expanded))
                        .kerning(-1.1)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.opacity)
                    Text(selected.detail)
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 40)
                        .padding(.top, 8)
                    action
                        .padding(.top, 14)
                }
                .frame(width: size.width)
                .position(x: size.width / 2, y: 672 * k)
            }
            .frame(width: size.width, height: size.height)
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.2), value: selection)
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .environment(\.colorScheme, .dark)
        .sensoryFeedback(.selection, trigger: selection)
        .alert("Ikonu se nepodařilo změnit", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") {}
        } message: {
            Text(error ?? "")
        }
    }

    private var dots: some View {
        HStack(spacing: 6) {
            ForEach(icons) { icon in
                Capsule()
                    .fill(icon.id == selection ? Color.white : Color.white.opacity(0.28))
                    .frame(width: icon.id == selection ? 18 : 6, height: 6)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: selection)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var action: some View {
        if selection == current {
            HStack(spacing: 8) {
                Circle()
                    .fill(Color.white)
                    .frame(width: 6, height: 6)
                Text("Tvoje ikona")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .frame(height: 34)
            .background(Color(white: 0.09), in: Capsule())
        } else {
            Button {
                apply(selected)
            } label: {
                Text(applying ? "Měním…" : "Použít ikonu")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.onAccent)
                    .padding(.horizontal, 20)
                    .frame(height: 34)
                    .background(Theme.brand, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(applying)
        }
    }

    private func apply(_ icon: DartiqoIcon) {
        guard UIApplication.shared.supportsAlternateIcons else {
            error = "Tohle zařízení měnit ikonu nedovolí."
            return
        }
        applying = true
        UIApplication.shared.setAlternateIconName(icon.iconName) { failure in
            Task { @MainActor in
                applying = false
                if let failure {
                    error = failure.localizedDescription
                } else {
                    current = icon.id
                    store.tapHaptic(.medium)
                }
            }
        }
    }
}

/// Telefon z předlohy: titanový rám natočený do perspektivy, tlačítka na levém boku,
/// velký zaoblený roh, přesahuje doprava a nahoru a dole mizí do tmy.
private struct PhoneBody: View {
    var size: CGSize

    var body: some View {
        let k = size.height / 874
        let width = size.width * 1.45
        let height = 640 * k
        let radius = 74 * k
        let side = 24 * k
        // Rezerva vlevo pro vystouplá tlačítka, jinak by je maska ořízla.
        let room = 12 * k
        ZStack(alignment: .topLeading) {
            sideBand(width: width, height: height, radius: radius, side: side, k: k)
                .offset(x: room)
            front(width: width, height: height, radius: radius, k: k)
                .offset(x: room + side)
        }
        .frame(width: width + side + room, height: height, alignment: .topLeading)
        // Silnější natočení: levý bok je blíž, telefon ubíhá doprava do hloubky.
        .rotation3DEffect(.degrees(26), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.5)
        // Předloha: telefon dohasne těsně nad tečkami (~580 bodů).
        .mask(
            LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.5), .init(color: .clear, location: 0.78)], startPoint: .top, endPoint: .bottom)
        )
        .offset(x: 40 * k, y: 83 * k)
        // Telefon přesahuje obrazovku, ale nesmí roztáhnout rozložení stránky.
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Bok telefonu: kovový pás s anténním proužkem a vystouplými tlačítky.
    private func sideBand(width: CGFloat, height: CGFloat, radius: CGFloat, side: CGFloat, k: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color(white: 0.30), location: 0),
                            .init(color: Color(white: 0.17), location: 0.25),
                            .init(color: Color(white: 0.09), location: 0.7),
                            .init(color: Color(white: 0.05), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: width, height: height)
            // Světlá linka po délce boku.
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(
                    LinearGradient(colors: [Color(white: 0.7), Color(white: 0.35), Color(white: 0.12)], startPoint: .top, endPoint: .bottom),
                    lineWidth: 1.2
                )
                .frame(width: width, height: height)
            // Anténní proužek přes bok.
            Rectangle()
                .fill(Color.black.opacity(0.85))
                .frame(width: side + 4 * k, height: 7 * k)
                .offset(y: 148 * k)
            // Akční tlačítko a hlasitost, vystouplé z boku.
            sideButton(height: 70 * k, k: k)
                .offset(x: -9 * k, y: 292 * k)
            sideButton(height: 84 * k, k: k)
                .offset(x: -9 * k, y: 398 * k)
        }
    }

    private func sideButton(height: CGFloat, k: CGFloat) -> some View {
        // Vystouplé tlačítko: světlá hrana zleva, tmavne k telefonu, odlesk nahoře.
        Capsule()
            .fill(
                LinearGradient(colors: [Color(white: 0.62), Color(white: 0.32), Color(white: 0.14)], startPoint: .leading, endPoint: .trailing)
            )
            .overlay(
                Capsule().fill(
                    LinearGradient(colors: [.white.opacity(0.35), .clear, .black.opacity(0.35)], startPoint: .top, endPoint: .bottom)
                )
            )
            .overlay(
                Capsule().strokeBorder(Color(white: 0.8).opacity(0.7), lineWidth: 1)
            )
            .frame(width: 14 * k, height: height)
            .shadow(color: .black.opacity(0.7), radius: 3 * k, x: 2 * k)
    }

    /// Čelo telefonu: rám a tmavý displej.
    private func front(width: CGFloat, height: CGFloat, radius: CGFloat, k: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color(white: 0.36), location: 0),
                            .init(color: Color(white: 0.13), location: 0.12),
                            .init(color: Color(white: 0.06), location: 0.4),
                            .init(color: Color(white: 0.04), location: 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(
                    LinearGradient(colors: [Color(white: 0.75).opacity(0.9), Color(white: 0.3).opacity(0.4), .clear], startPoint: .topLeading, endPoint: .center),
                    lineWidth: 1.5
                )
            RoundedRectangle(cornerRadius: radius - 12 * k, style: .continuous)
                .fill(
                    RadialGradient(colors: [Color(white: 0.11), Color(white: 0.03), .black], center: UnitPoint(x: 0.4, y: 0.3), startRadius: 0, endRadius: width * 0.7)
                )
                .padding(12 * k)
        }
        .frame(width: width, height: height)
    }
}

/// Ikony uvnitř telefonu: vybraná ostře uprostřed, sousední vedle rozostřené jako v hloubce ostrosti.
private struct IconCarousel: View {
    var icons: [DartiqoIcon]
    @Binding var selection: String
    var size: CGSize
    @GestureState private var drag: CGFloat = 0

    var body: some View {
        let k = size.height / 874
        let spacing = 138 * k
        let index = CGFloat(icons.firstIndex { $0.id == selection } ?? 0)
        let position = index - drag / spacing
        ZStack {
            ForEach(Array(icons.enumerated()), id: \.element.id) { offset, icon in
                let distance = CGFloat(offset) - position
                if abs(distance) < 2.2 {
                    GlossyIcon(icon: icon, side: 94 * k)
                        .scaleEffect(1 - min(1, abs(distance)) * 0.06)
                        .blur(radius: min(1, abs(distance)) * 7)
                        .opacity(1 - min(1, abs(distance)) * 0.45)
                        .offset(x: distance * spacing)
                        .zIndex(-Double(abs(distance)))
                }
            }
        }
        .frame(width: size.width, height: 200 * k)
        .contentShape(Rectangle())
        .gesture(
            DragGesture()
                .updating($drag) { value, state, _ in state = value.translation.width }
                .onEnded { value in
                    // Jedno tažení posune nejvýš o jednu ikonu, ať se nic nepřeskočí.
                    let moved = -(value.predictedEndTranslation.width) / spacing
                    let step = moved > 0.3 ? 1 : (moved < -0.3 ? -1 : 0)
                    let target = Int(index) + step
                    let clamped = max(0, min(icons.count - 1, target))
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                        selection = icons[clamped].id
                    }
                }
        )
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: selection)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ikona \(icons.first { $0.id == selection }?.title ?? "")")
        .accessibilityAdjustableAction { direction in
            let current = Int(index)
            let next = direction == .increment ? current + 1 : current - 1
            if icons.indices.contains(next) { selection = icons[next].id }
        }
    }
}

/// Ikona s objemem: odlesk zleva shora, tmavší spodní hrana a hluboký stín.
private struct GlossyIcon: View {
    var icon: DartiqoIcon
    var side: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: side * 0.225, style: .continuous)
        VStack(spacing: side * 0.13) {
            Image(icon.preview)
                .resizable()
                .scaledToFill()
                .frame(width: side, height: side)
                .overlay {
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.28), location: 0),
                            .init(color: .white.opacity(0.06), location: 0.35),
                            .init(color: .clear, location: 0.55),
                            .init(color: .black.opacity(0.28), location: 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.05), .black.opacity(0.4)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 1
                    )
                }
                .shadow(color: .black.opacity(0.7), radius: side * 0.12, y: side * 0.1)
            Text("Dartiqo")
                .font(.system(size: side * 0.19, weight: .medium))
                .foregroundStyle(.white)
        }
        .rotation3DEffect(.degrees(10), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
    }
}

#if DEBUG
#Preview {
    NavigationStack { AppIconPicker() }.dartiqoPreview()
}
#endif
