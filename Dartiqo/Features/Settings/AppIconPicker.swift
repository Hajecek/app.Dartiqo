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

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $selection) {
                ForEach(icons) { icon in
                    PhoneMockup(icon: icon)
                        .tag(icon.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(maxHeight: .infinity)

            dots
                .padding(.bottom, 30)

            Text(selected.title)
                .font(.system(size: 44, weight: .black).width(.expanded))
                .kerning(-1.2)
                .foregroundStyle(.white)
                .contentTransition(.opacity)
            Text(selected.detail)
                .font(.system(size: 16))
                .foregroundStyle(.white.opacity(0.55))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.top, 8)
                .frame(minHeight: 48, alignment: .top)

            action
                .padding(.top, 14)
                .padding(.bottom, 40)
        }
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
        HStack(spacing: 7) {
            ForEach(icons) { icon in
                Capsule()
                    .fill(icon.id == selection ? Color.white : Color.white.opacity(0.3))
                    .frame(width: icon.id == selection ? 22 : 7, height: 7)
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
                    .frame(width: 7, height: 7)
                Text("Tvoje ikona")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 18)
            .frame(height: 44)
            .background(Color(white: 0.1), in: Capsule())
        } else {
            Button {
                apply(selected)
            } label: {
                Text(applying ? "Měním…" : "Použít ikonu")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.onAccent)
                    .padding(.horizontal, 26)
                    .frame(height: 44)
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

/// Bok telefonu s domovskou obrazovkou a velkou ikonou s popiskem.
private struct PhoneMockup: View {
    var icon: DartiqoIcon

    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            let width = height * 0.62
            ZStack {
                RoundedRectangle(cornerRadius: width * 0.16, style: .continuous)
                    .fill(Color(white: 0.04))
                    .overlay {
                        RoundedRectangle(cornerRadius: width * 0.16, style: .continuous)
                            .strokeBorder(
                                LinearGradient(colors: [Color(white: 0.5), Color(white: 0.12), Color(white: 0.3)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                lineWidth: 5
                            )
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: width * 0.13, style: .continuous)
                            .fill(
                                RadialGradient(colors: [Color(white: 0.12), .black], center: .center, startRadius: 0, endRadius: width * 0.7)
                            )
                            .padding(10)
                    }
                    .frame(width: width, height: height * 1.05)
                    .offset(x: width * 0.28, y: height * 0.05)
                    .mask(
                        LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.7), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom)
                    )
                    .mask(
                        // Telefon mizí doprava do tmy, žádná ostrá hrana.
                        LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.62), .init(color: .clear, location: 0.86)], startPoint: .leading, endPoint: .trailing)
                    )

                VStack(spacing: 10) {
                    Image(icon.preview)
                        .resizable()
                        .scaledToFit()
                        .frame(width: width * 0.4, height: width * 0.4)
                        .clipShape(RoundedRectangle(cornerRadius: width * 0.4 * 0.225, style: .continuous))
                        .shadow(color: .black.opacity(0.6), radius: 18, y: 10)
                    Text("Dartiqo")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white)
                }
                .offset(x: width * 0.02, y: -height * 0.02)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ikona \(icon.title)")
    }
}

#if DEBUG
#Preview {
    NavigationStack { AppIconPicker() }.dartiqoPreview()
}
#endif
