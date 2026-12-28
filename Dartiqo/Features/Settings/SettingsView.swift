import SwiftUI
import UIKit
import PhotosUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @ObservedObject private var account = DartiqoAccount.shared
    @State private var name = ""
    @State private var deletion = false
    @State private var confirmLogout = false
    @AppStorage(SocialChatEffectSettings.animationsKey) private var chatEffectAnimations = true
    @AppStorage(SocialChatEffectSettings.soundKey) private var chatEffectSound = true
    @State private var exporting = false
    @State private var document: JSONDocument?
    @State private var exportError: String?
    @State private var photoItem: PhotosPickerItem?
    /// Výběr avataru stejný jako v profilu, vyroste z fotky v kartě.
    @State private var showAvatar = false
    @State private var avatarFrame: CGRect = .zero
    @FocusState private var nameFocused: Bool
    @State private var page = PageShape.last
    /// Vybraná skupina a otevřená položka ve velkém okně.
    @State private var place = SettingsPlace()

    private var splits: Bool { page != .phone }

    private var lockGraceSelection: Int {
        let value = store.data.lockGraceSeconds ?? Int(InactivityLock.defaultGrace)
        return [0, 30, 60, 300].contains(value) ? value : Int(InactivityLock.defaultGrace)
    }

    /// Stav účtu u položky Safety: „V pořádku“, nebo počet prohřešků / „Omezeno“.
    private var standingValue: String? {
        guard let standing = SafetyCenter.shared.standing else { return nil }
        if SafetyCenter.shared.activePublishBlock != nil { return "Omezeno" }
        if standing.activeStrikes > 0 { return SafetyStandingSummary.strikesLabel(standing.activeStrikes) }
        return "V pořádku"
    }

    private var standingTint: Color? {
        guard let standing = SafetyCenter.shared.standing else { return nil }
        return SafetyCenter.shared.activePublishBlock != nil || standing.activeStrikes > 0 ? Theme.warning : Theme.positive
    }

    private var sections: [SettingsSection] { SettingsSection.list(signedIn: account.user != nil) }

    var body: some View {
        Group {
            if splits || place.page != nil {
                SettingsColumns(place: $place, splits: splits, sections: sections, content: section)
            } else {
                everything
            }
        }
        .tracksPage($page)
        // V užším okně patří zpět k otevřené položce, ne k celému nastavení.
        .navigationBarBackButtonHidden(!splits && place.page != nil)
        // Nadpis otevřené položky stojí nad ní, ne uprostřed celého okna.
        .toolbar(removing: place.page != nil ? .title : nil)
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .environment(\.colorScheme, .dark)
        .overlay {
            if showAvatar {
                AvatarPicker(isPresented: $showAvatar, source: avatarFrame)
            }
        }
        .task {
            if account.user != nil { await SafetyCenter.shared.refreshStanding() }
        }
        .onAppear {
            name = store.profile?.name ?? ""
        }
        .onChange(of: sections) { _, sections in place.keep(in: sections) }
            .logoutConfirmation(isPresented: $confirmLogout)
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    guard let data = try? await item.loadTransferable(type: Data.self),
                          let image = UIImage(data: data) else { return }
                    store.setPhoto(image)
                }
            }
            .onChange(of: store.data.appearance) { _, _ in store.save() }
            .onChange(of: store.data.haptics) { _, _ in store.save() }
            .onChange(of: store.data.voice) { _, _ in store.save() }
            .confirmationDialog("Smazat všechny hry a statistiky tohoto účtu v telefonu?", isPresented: $deletion, titleVisibility: .visible) {
                Button("Smazat natrvalo", role: .destructive) { store.deleteProfile() }
                Button("Zrušit", role: .cancel) {}
            }
            .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "Dartiqo-export") { result in if case .failure(let error) = result { exportError = error.localizedDescription } }
            .alert("Export dat", isPresented: Binding(get: { exportError != nil }, set: { if !$0 { exportError = nil } })) { Button("OK") {} } message: { Text(exportError ?? "") }
    }

    /// Všechny skupiny pod sebou: iPhone a úzké okno.
    private var everything: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Nastavení")
                    .font(.system(size: 46, weight: .black).width(.expanded))
                    .kerning(-1.4)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, 26)
                    .accessibilityAddTraits(.isHeader)

                profile

                SettingsHeader("Obecné")
                general
                SettingsHeader("Přizpůsobení")
                personal
                SettingsHeader("Zprávy")
                messages
                SettingsHeader("Soukromí")
                privacy
                if account.user != nil { safety }
                SettingsHeader("Data a nápověda")
                dataAndHelp
                SettingsHeader("Účet")
                accountActions
            }
            .padding(.bottom, 48)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    @ViewBuilder
    private func section(_ section: SettingsSection) -> some View {
        switch section {
        case .profile: profile
        case .general: general
        case .personal: personal
        case .messages: messages
        case .privacy: privacy
        case .safety: safety
        case .data: dataAndHelp
        case .account: accountActions
        }
    }

    private var general: some View {
        SettingsGroup {
            SettingsLink(symbol: "person.badge.key.fill", title: "Dartiqo účet", value: accountValue, valueTint: account.user != nil ? Theme.positive : nil, page: .account)
            SettingsMenuRow(symbol: "circle.lefthalf.filled", title: "Vzhled", value: appearanceTitle) {
                Picker("Vzhled", selection: $store.data.appearance) {
                    Text("Tmavý").tag("dark")
                    Text("Světlý").tag("light")
                    Text("Podle systému").tag("system")
                }
            }
            SettingsLink(symbol: "app.badge.fill", title: "Ikona aplikace", value: DartiqoIcon.current.title, page: .icon)
            SettingsLink(symbol: "camera.viewfinder", title: "Kalibrace terče", value: calibrationValue, isLast: true, page: .calibration)
        }
    }

    @ViewBuilder
    private var personal: some View {
        SettingsGroup {
            SettingsToggleRow(symbol: "iphone.radiowaves.left.and.right", title: "Haptická odezva", isOn: $store.data.haptics)
            SettingsToggleRow(symbol: "speaker.wave.2.fill", title: "Hlasové hlášení skóre", isOn: $store.data.voice)
            SettingsLink(symbol: "waveform.and.mic", title: "Komentátor", value: store.commentator.title, page: .commentator)
            SettingsToggleRow(symbol: "cpu", title: "Adaptivní bot", isOn: Binding(
                get: { store.data.adaptiveAI != false },
                set: { store.data.adaptiveAI = $0; store.save() }
            ), isLast: true)
        }
        SettingsFootnote("Adaptivní bot mezi zápasy srovná obtížnost s tvými posledními legy.")
    }

    @ViewBuilder
    private var messages: some View {
        SettingsGroup {
            SettingsToggleRow(symbol: "sparkles", title: "Animace efektů", isOn: $chatEffectAnimations)
            SettingsToggleRow(symbol: "speaker.wave.2", title: "Zvuk efektů", isOn: $chatEffectSound, isLast: true)
        }
        SettingsFootnote("Efekty 180, Bullseye, Game Shot a 9 Darter ve zprávách. Při zapnutém Omezení pohybu se místo animace ukáže jen krátký nápis.")
    }

    @ViewBuilder
    private var privacy: some View {
        SettingsGroup {
            SettingsToggleRow(symbol: "faceid", title: "Zámek aplikace", isOn: Binding(
                get: { store.data.biometricLock },
                set: { value in
                    if value { Task { await store.authenticate(enabling: true) } } else { store.disableBiometricLock() }
                }
            ), isLast: !store.data.biometricLock)
            if store.data.biometricLock {
                SettingsMenuRow(symbol: "timer", title: "Zamknout po", value: graceTitle, isLast: true) {
                    Picker("Po době na pozadí", selection: Binding(get: { lockGraceSelection }, set: { store.setLockGrace($0) })) {
                        Text("Hned").tag(0)
                        Text("30 sekund").tag(30)
                        Text("1 minuta").tag(60)
                        Text("5 minut").tag(300)
                    }
                }
            }
        }
        SettingsFootnote(store.authError ?? "Po zvolené době na pozadí se objeví zámek. Odemkne ho Face ID, Touch ID nebo kód zařízení.")
        if account.user != nil {
            SettingsGroup {
                SettingsLink(symbol: "lock.shield.fill", title: "Soukromí na Social", value: nil, isLast: true, page: .socialPrivacy)
            }
            .padding(.top, splits ? 18 : 0)
            SettingsFootnote("Kdo uvidí tvé příspěvky, kdo je smí komentovat a sdílet, soukromý profil.")
        }
    }

    /// Dartiqo Safety Shield.
    @ViewBuilder
    private var safety: some View {
        SettingsGroup {
            SettingsLink(symbol: "checkmark.shield.fill", title: SafetyText.settingsStanding, value: standingValue, valueTint: standingTint, page: .standing)
            SettingsLink(symbol: "hand.raised.fill", title: SafetyText.settingsBlocked, value: nil, page: .blocked)
            SettingsLink(symbol: "flag.fill", title: SafetyText.settingsReports, value: nil, isLast: true, page: .reports)
        }
        SettingsFootnote(SafetyText.settingsFootnote)
    }

    private var dataAndHelp: some View {
        SettingsGroup {
            SettingsButtonRow(symbol: "square.and.arrow.up", title: "Exportovat data (JSON)") {
                do { document = try store.export(); exporting = true } catch { exportError = error.localizedDescription }
            }
            SettingsLink(symbol: "book.fill", title: "Pravidla a ovládání", value: nil, page: .rules)
            SettingsLink(symbol: "star.circle.fill", title: "Za co dostávám XP", value: nil, page: .xp)
            SettingsInfoRow(symbol: "antenna.radiowaves.left.and.right", title: "Provoz", value: account.user != nil ? "Online" : "Offline", isLast: true)
        }
    }

    private var accountActions: some View {
        SettingsGroup {
            if account.isGuest {
                SettingsButtonRow(symbol: "person.crop.circle.badge.plus", title: "Přihlásit se k účtu") {
                    store.signOut(); account.leaveGuest()
                }
            } else {
                SettingsButtonRow(symbol: "rectangle.portrait.and.arrow.right", title: "Odhlásit se", destructive: true) {
                    confirmLogout = true
                }
            }
            SettingsButtonRow(symbol: "trash.fill", title: "Smazat hry v telefonu", destructive: true, isLast: true) {
                deletion = true
            }
        }
    }

    /// Fotka a přezdívka na začátku nastavení.
    /// Karta profilu: velký avatar uprostřed, jméno pod ním k přímé úpravě a akce s fotkou jako kapsle.
    private var profile: some View {
        let changed = !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && name != (store.profile?.name ?? "")
        let hasPhoto = store.profile?.photoJPEG != nil
        return VStack(spacing: 0) {
            Button {
                store.tapHaptic()
                showAvatar = true
            } label: {
                ProfileBadge(size: 108)
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "pencil")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Theme.onAccent)
                            .frame(width: 32, height: 32)
                            .background(Theme.brand, in: Circle())
                            .overlay(Circle().strokeBorder(Color(white: 0.085), lineWidth: 3))
                            .offset(x: 2, y: 2)
                    }
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { avatarFrame = $0 }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Změnit avatar")
            .padding(.top, 28)

            // Jméno přímo v kartě: velkým písmem, s tužkou, uložení se ukáže až po změně.
            HStack(spacing: 8) {
                TextField("Přezdívka", text: $name)
                    .textContentType(.nickname)
                    .font(.system(size: 26, weight: .black).width(.expanded))
                    .kerning(-0.6)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .submitLabel(.done)
                    .focused($nameFocused)
                    .onSubmit(saveName)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.top, 18)

            Text(store.profile?.username.map { "@\($0)" } ?? "Přezdívka se ukazuje v zápasech")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.4))
                .padding(.top, 4)

            Group {
                if changed {
                    HStack(spacing: 10) {
                        Button {
                            name = store.profile?.name ?? ""
                            nameFocused = false
                        } label: {
                            Text("Zrušit")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(Color(white: 0.16), in: Capsule())
                        }
                        Button {
                            saveName()
                            nameFocused = false
                        } label: {
                            Text("Uložit jméno")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.onAccent)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(Theme.brand, in: Capsule())
                        }
                    }
                } else {
                    HStack(spacing: 10) {
                        Button {
                            store.tapHaptic()
                            showAvatar = true
                        } label: {
                            Label("Změnit fotku", systemImage: "camera.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(Color(white: 0.16), in: Capsule())
                        }
                        if hasPhoto {
                            Button {
                                store.setAvatar(nil, id: nil)
                                store.feedback()
                            } label: {
                                Label("Odebrat", systemImage: "trash")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color(red: 1, green: 0.36, blue: 0.33))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 44)
                                    .background(Color(red: 1, green: 0.36, blue: 0.33).opacity(0.14), in: Capsule())
                            }
                        }
                    }
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18)
            .padding(.top, 22)
            .padding(.bottom, 20)
            .animation(.easeOut(duration: 0.18), value: changed)
        }
        .frame(maxWidth: .infinity)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .padding(.horizontal, 20)
    }

    private func saveName() {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        store.rename(name)
        store.feedback()
    }

    private var accountValue: String? {
        if let user = account.user { return "@\(user.username)" }
        return account.isGuest ? "Bez účtu" : nil
    }

    private var appearanceTitle: String {
        switch store.data.appearance {
        case "light": return "Světlý"
        case "system": return "Systém"
        default: return "Tmavý"
        }
    }

    private var graceTitle: String {
        switch lockGraceSelection {
        case 0: return "Hned"
        case 30: return "30 s"
        case 60: return "1 min"
        default: return "5 min"
        }
    }

    private var calibrationValue: String {
        guard store.boardMapper != nil else { return "Není" }
        if let quality = store.boardCalibration?.quality { return "\(Int((quality * 100).rounded())) %" }
        return "Hotovo"
    }
}

// MARK: - Kalibrace terče

/// Soubor připravený ke sdílení.
private struct ExportedFile: Identifiable {
    let url: URL
    var id: URL { url }
}

/// Systémové sdílení (AirDrop, Soubory, pošta).
private struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// Autoscore: stav kalibrace terče, úspěšnost kamery a akce. Ve stejném stylu jako nastavení.
private struct CalibrationPage: View {
    @AppStorage(MomentStore.enabledKey) private var momentsOn = true
    @EnvironmentObject private var store: AppStore
    @State private var confirmClear = false
    /// Kolik oprav na fotce je v telefonu uloženo i se snímky (`TipSamples`).
    @State private var shots = 0
    @State private var confirmForgetShots = false
    @State private var packing = false
    @State private var exported: ExportedFile?

    private var calibration: BoardCalibration? { store.boardCalibration }
    private var mapped: Bool { store.boardMapper != nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Kalibrace")
                    .font(.system(size: 46, weight: .black).width(.expanded))
                    .kerning(-1.4)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .accessibilityAddTraits(.isHeader)

                statusCard
                    .padding(.horizontal, 20)
                    .padding(.top, 22)

                SettingsGroup {
                    // Kamera potřebuje celé okno, neotvírá se vedle seznamu.
                    NavigationLink {
                        BoardCalibrationView(initial: store.boardCalibration)
                    } label: {
                        SettingsRowLayout(symbol: "camera.viewfinder", title: mapped ? "Kalibrovat znovu" : "Nastavit terč", isLast: true) {
                            SettingsValue(value: nil, tint: nil)
                        }
                    }
                    .buttonStyle(SettingsPressStyle())
                }
                .padding(.top, 14)

                if let calibration, mapped {
                    SettingsHeader("Kamera")
                    SettingsGroup {
                        SettingsInfoRow(symbol: "scope", title: "Rozpoznání", value: calibration.isManual == true ? "Ručně" : "Automaticky")
                        if let accuracy = store.cameraAccuracy {
                            SettingsInfoRow(symbol: "target", title: "Úspěšnost hodů", value: "\(Int((accuracy.rate * 100).rounded())) %")
                        } else if calibration.isCameraMapped {
                            SettingsInfoRow(symbol: "target", title: "Úspěšnost hodů", value: "Zatím bez hodů")
                        }
                        if let date = calibration.calibratedAt {
                            SettingsInfoRow(symbol: "calendar", title: "Nastaveno", value: date.formatted(.dateTime.day().month().year()))
                        }
                        SettingsInfoRow(symbol: "brain", title: "Naučeno z oprav", value: "\(store.learnedCorrections)")
                        SettingsInfoRow(symbol: "photo.on.rectangle", title: "Snímky z oprav", value: "\(shots)", isLast: true)
                    }
                    if let accuracy = store.cameraAccuracy {
                        SettingsFootnote("Úspěšnost je z posledních \(accuracy.count) hodů, které nebylo potřeba opravit.")
                    }
                    if shots > 0 {
                        SettingsFootnote("Ke každé opravě na fotce se uloží terč před šipkou a po ní s hrotem, který jsi označil. Snímky zůstávají v telefonu, ven se dostanou jen exportem. Dá se na nich doučit rozpoznávání hrotů pro tvůj terč a šipky.")
                    }
                }

                SettingsHeader("Moments")
                SettingsGroup {
                    SettingsToggleRow(symbol: "film.stack", title: "Nahrávat Moments", isOn: $momentsOn, isLast: true)
                }
                SettingsFootnote("V zápase přes kameru se samy uloží krátká videa z kamery se zvukem z mikrofonu: 180, kolo 140+, zavření 100+, vyhraný leg nebo zápas a občas i náhodné kolo. Najdeš je v Profilu pod Moments.")

                if calibration != nil {
                    SettingsHeader("Údržba")
                    SettingsGroup {
                        if store.learnedCorrections > 0 {
                            SettingsButtonRow(symbol: "arrow.counterclockwise", title: "Zapomenout opravy") {
                                store.forgetLearning()
                                store.feedback()
                            }
                        }
                        if shots > 0 {
                            SettingsButtonRow(symbol: "square.and.arrow.up", title: packing ? "Chystám snímky…" : "Exportovat snímky z oprav") {
                                exportShots()
                            }
                            .disabled(packing)
                            SettingsButtonRow(symbol: "trash", title: "Smazat snímky z oprav", destructive: true) {
                                confirmForgetShots = true
                            }
                        }
                        SettingsButtonRow(symbol: "trash.fill", title: "Vymazat kalibraci", destructive: true, isLast: true) {
                            confirmClear = true
                        }
                    }
                }

                SettingsFootnote("Kamera najde terč podle barev segmentů a uloží mapu. Když ho nenajde, nastavíš ho ručně pěti body. V zápase zvol zápis Kamera. Když hod zapíše špatně, klepni na něj a oprav ho na fotce: posuneš křížek na hrot šipky. Nová kalibrace začíná učení od nuly.")
                    .padding(.top, 14)
            }
            .padding(.bottom, 48)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .environment(\.colorScheme, .dark)
        .confirmationDialog("Vymazat kalibraci terče?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Vymazat", role: .destructive) { store.clearBoardCalibration() }
            Button("Zrušit", role: .cancel) {}
        } message: {
            Text("Zápis kamerou bude potřeba znovu nastavit.")
        }
        .confirmationDialog("Smazat snímky z oprav?", isPresented: $confirmForgetShots, titleVisibility: .visible) {
            Button("Smazat", role: .destructive) {
                TipSamples.shared.removeAll()
                shots = TipSamples.shared.count
                store.feedback()
            }
            Button("Zrušit", role: .cancel) {}
        } message: {
            Text("Z telefonu zmizí \(shots) uložených oprav i se snímky. Zapsané zápasy se nemění.")
        }
        .sheet(item: $exported) { file in
            ShareSheet(items: [file.url])
        }
        .task { shots = TipSamples.shared.count }
    }

    /// Zabalí opravy do jednoho souboru a nabídne ho ke sdílení.
    private func exportShots() {
        guard !packing else { return }
        packing = true
        Task.detached(priority: .userInitiated) {
            let url = TipSamples.shared.archive()
            await MainActor.run {
                packing = false
                exported = url.map(ExportedFile.init)
            }
        }
    }

    /// Velký stav: jak dobře mapa sedí, nebo že terč ještě není nastavený.
    private var statusCard: some View {
        let quality = mapped ? calibration?.quality : nil
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.brand)
                Text("AUTOSCORE")
                    .font(.system(size: 13, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.6))
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(headline(quality))
                    .font(.system(size: 34, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(mapped ? tint(quality ?? 1) : .white)
                Text(mapped ? (quality == nil ? "terč je nastavený" : "shoda mapy") : "terč není nastavený")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
            }
            if let quality {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.1))
                        Capsule()
                            .fill(tint(quality))
                            .frame(width: max(6, proxy.size.width * min(1, max(0, quality))))
                    }
                }
                .frame(height: 5)
            }
            Text(mapped ? "Kamera v zápase zapisuje hody sama. Oprav ty, které netrefí, a mapa se zpřesní." : "Namiř telefon na terč a kamera ho najde podle barev. Pak bude zapisovat hody za tebe.")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.45))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func headline(_ quality: Double?) -> String {
        guard mapped else { return "Není" }
        guard let quality else { return "Hotovo" }
        return "\(Int((quality * 100).rounded())) %"
    }

    private func tint(_ value: Double) -> Color {
        value >= 0.75 ? Theme.brand : value >= 0.5 ? .orange : Color(red: 1, green: 0.36, blue: 0.33)
    }
}

// MARK: - Komentátor

/// Výběr hlasu komentátora a vstup do nahrávek, ve stejném stylu jako nastavení.
private struct CommentatorPage: View {
    @EnvironmentObject private var store: AppStore

    private var total: Int { CommentaryCue.all.count }
    private var count: Int { store.commentaryCount }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Komentátor")
                    .font(.system(size: 46, weight: .black).width(.expanded))
                    .kerning(-1.4)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, 8)
                    .accessibilityAddTraits(.isHeader)

                SettingsHeader("Hlas")
                SettingsGroup {
                    ForEach(Array(Commentator.allCases.enumerated()), id: \.element.id) { index, item in
                        choiceRow(item, isLast: index == Commentator.allCases.count - 1)
                    }
                }
                SettingsFootnote("Hlášení čte dosažené skóre nahlas. Můj hlas pustí tvoje nahrávky, chybějící situace dočte výchozí hlas.")

                NavigationLink {
                    CommentaryLibraryView()
                } label: {
                    recordingsCard
                }
                .buttonStyle(SettingsPressStyle())
                .padding(.horizontal, 20)
                .padding(.top, 30)
                SettingsFootnote("Hlasový zápis (mikrofon v zápase) je zvlášť — řekneš šipku nebo součet kola.")
            }
            .padding(.bottom, 48)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .environment(\.colorScheme, .dark)
    }

    private func choiceRow(_ item: Commentator, isLast: Bool) -> some View {
        let selected = store.commentator == item
        return Button {
            guard !selected else { return }
            store.commentator = item
            store.selectionHaptic()
        } label: {
            HStack(spacing: 0) {
                Image(systemName: item == .system ? "speaker.wave.2.fill" : "person.wave.2.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 54)
                    .padding(.trailing, 6)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.system(size: 17))
                        .foregroundStyle(.white)
                    Text(detail(item))
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.45))
                        .lineLimit(1)
                }
                Spacer(minLength: 12)
                Image(systemName: "checkmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .opacity(selected ? 1 : 0)
                    .padding(.trailing, 22)
                    .accessibilityHidden(true)
            }
            .frame(height: 70)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
                if !isLast { SettingsDivider() }
            }
        }
        .buttonStyle(SettingsPressStyle())
        .animation(.easeOut(duration: 0.15), value: selected)
        .accessibilityLabel("\(item.title), \(detail(item))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func detail(_ item: Commentator) -> String {
        switch item {
        case .system: return "Čte dosažené skóre"
        case .custom: return count == 0 ? "Zatím bez nahrávek" : CommentaryCopy.countPhrase(count)
        }
    }

    /// Karta s postupem nahrávání: kolik situací už je namluvených.
    private var recordingsCard: some View {
        let fraction = total > 0 ? Double(count) / Double(total) : 0
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "waveform.and.mic")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.brand)
                Text("NAHRÁVKY")
                    .font(.system(size: 13, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.6))
                Spacer(minLength: 8)
                Image(systemName: "arrowtriangle.right.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.55))
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(count)")
                    .font(.system(size: 34, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(count == 0 ? .white : Theme.brand)
                Text("z \(total) situací")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.1))
                    Capsule()
                        .fill(Theme.brand)
                        .frame(width: count == 0 ? 0 : max(6, proxy.size.width * fraction))
                }
            }
            .frame(height: 5)
            Text(count == 0 ? "Namluv skóre kola od 1 do 180 a zvláštní momenty." : "Doplň chybějící hlášky, ať zní všechno tvým hlasem.")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.45))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(count == 0 ? "Nahrávky, zatím žádné" : "Nahrávky, \(count) z \(total)")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Stavební prvky nastavení

/// Podstránka se systémovým formulářem, pro části s bohatším obsahem (kalibrace, komentátor).
private struct SettingsFormPage<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content

    var body: some View {
        Form { content }
            .scrollContentBackground(.hidden)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .environment(\.colorScheme, .dark)
    }
}

private struct SettingsHeader: View {
    var title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 13, weight: .semibold))
            .kerning(1.2)
            .foregroundStyle(.white.opacity(0.42))
            .padding(.horizontal, 25)
            .padding(.top, 30)
            .padding(.bottom, 12)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct SettingsFootnote: View {
    var text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(.white.opacity(0.35))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 25)
            .padding(.top, 10)
    }
}

private struct SettingsGroup<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(.horizontal, 20)
    }
}

private struct SettingsDivider: View {
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        Rectangle()
            .fill(Color.white.opacity(0.08))
            .frame(height: 1 / displayScale)
            .padding(.leading, 60)
    }
}

/// Ikona, název a vpravo hodnota nebo ovladač. Společný tvar všech řádků.
private struct SettingsRowLayout<Trailing: View>: View {
    var symbol: String
    var title: String
    var tint: Color = .white
    var isLast: Bool
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 0) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 54)
                .padding(.trailing, 6)
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 17))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 12)
            trailing
        }
        .frame(height: 64)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            if !isLast { SettingsDivider() }
        }
    }
}

private struct SettingsValue: View {
    var value: String?
    var tint: Color?

    var body: some View {
        HStack(spacing: 20) {
            if let value {
                Text(value)
                    .font(.system(size: 17))
                    .monospacedDigit()
                    .foregroundStyle(tint ?? .white.opacity(0.45))
                    .lineLimit(1)
            }
            Image(systemName: "arrowtriangle.right.fill")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.55))
        }
        .padding(.trailing, 22)
    }
}

private struct SettingsLink: View {
    @Environment(\.settingsPlace) private var place
    var symbol: String
    var title: String
    var value: String?
    var valueTint: Color?
    var isLast = false
    var page: SettingsPage

    var body: some View {
        Group {
            if let place {
                Button { place.wrappedValue.open(page) } label: { row }
            } else {
                NavigationLink { page.view } label: { row }
            }
        }
        .buttonStyle(SettingsPressStyle())
    }

    private var row: some View {
        SettingsRowLayout(symbol: symbol, title: title, isLast: isLast) {
            SettingsValue(value: value, tint: valueTint)
        }
    }
}

extension SettingsPage {
    @MainActor @ViewBuilder
    var view: some View {
        switch self {
        case .account: AccountView()
        case .icon: AppIconPicker()
        case .calibration: CalibrationPage()
        case .commentator: CommentatorPage()
        case .socialPrivacy: SocialPrivacySettingsView()
        case .standing: SafetyStandingView()
        case .blocked: SafetyBlockedView()
        case .reports: SafetyReportsView()
        case .rules: RulesView()
        case .xp: XPInfoView()
        }
    }
}

private struct SettingsMenuRow<Choices: View>: View {
    var symbol: String
    var title: String
    var value: String
    var isLast = false
    @ViewBuilder var choices: Choices

    var body: some View {
        Menu {
            choices
        } label: {
            SettingsRowLayout(symbol: symbol, title: title, isLast: isLast) {
                SettingsValue(value: value, tint: nil)
            }
        }
        .buttonStyle(SettingsPressStyle())
        .accessibilityLabel("\(title), \(value)")
    }
}

private struct SettingsToggleRow: View {
    var symbol: String
    var title: String
    @Binding var isOn: Bool
    var isLast = false

    var body: some View {
        SettingsRowLayout(symbol: symbol, title: title, isLast: isLast) {
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .tint(Color(red: 0.12, green: 0.72, blue: 0.33))
                .padding(.trailing, 18)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct SettingsButtonRow: View {
    var symbol: String
    var title: String
    var destructive = false
    var isLast = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            SettingsRowLayout(symbol: symbol, title: title, tint: destructive ? Color(red: 1, green: 0.36, blue: 0.33) : .white, isLast: isLast) {
                EmptyView()
            }
        }
        .buttonStyle(SettingsPressStyle())
    }
}

private struct SettingsInfoRow: View {
    var symbol: String
    var title: String
    var value: String
    var isLast = false

    var body: some View {
        SettingsRowLayout(symbol: symbol, title: title, isLast: isLast) {
            Text(value)
                .font(.system(size: 17))
                .foregroundStyle(.white.opacity(0.45))
                .padding(.trailing, 22)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct SettingsPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.white.opacity(configuration.isPressed ? 0.07 : 0))
            .animation(.easeOut(duration: configuration.isPressed ? 0.05 : 0.25), value: configuration.isPressed)
    }
}

struct RulesView: View {
    var body: some View {
        List {
            Section("Zápis") {
                Text("U X01 můžeš zapisovat součet kola. Při zavření potvrdíš počet šipek i správné pravidlo out. Tlačítko BUST zapíše přehoz s vybraným počtem šipek. Způsob zápisu změníš v nabídce zápasu. U součtů historie neuvádí domyšlené segmenty.\n\nPro přesný zápis vyber Single, Double nebo Triple a číslo, nebo klepni na pole terče. Skóre se ihned změní. Pro 25 a bull použij samostatná tlačítka. VEDLE je šipka bez bodů. Třetí šipka, přehoz nebo zavření automaticky ukončí návštěvu.")
                Text("Zpět vrátí poslední lidskou šipku a odstraní i případnou odpověď bota. Odchod přes křížek může rozehraný zápas uložit. Uložení konečného výsledku přidá zápas do historie a přidělí XP.")
            }
            Section("Hlasový zápis") {
                Text("V zápase zvol způsob zápisu Hlas — poslech běží sám. Mezi hodama udělej krátkou pauzu, šipka nebo součet se zapíše automaticky. Funguje jen na fyzickém iPhonu (ne v simulátoru), ideálně s internetem.")
                Text("Šipky: „trojitá dvacet“, „dvojitá šestnáct“, „T20“, „bull“, „mimo“. Více šipek: „dvacet a dvacet a pět“ nebo „t20 t20 t20“.")
                Text("Součet: „sto osmdesát“, „sto čtyřicet“, „dvacet šest“, „180“. „Přehoz“ nebo „bust“ nabídne zápis přehozu.")
            }
            Section("X01") { Text("Odečítej ze 101, 301, 501, 701 nebo 1001 přesně na nulu. Double out vyžaduje poslední šipku double nebo bull 50. Master out umožňuje i triple. Straight out libovolný zásah. Přehoz vrací skóre na začátek návštěvy. U double/master out je i zůstatek 1 přehoz. Double in započítává body až od prvního doublu.") }
            Section("Cricket") { Text("Čísla se volí při založení hry. Výchozí jsou 15 až 20 a bull. Ve hře se ukážou jen ta. Single je jeden zásah, double dva, triple tři. Tři zásahy zavřou číslo. Nadbytečné zásahy přidají body, pokud alespoň jeden soupeř číslo ještě nezavřel. Pro výhru musíš zavřít všechna zvolená čísla a nemít méně bodů než kterýkoli soupeř. Ve variantě bez bodů vyhrává první, kdo vše zavře.") }
            Section("Kolem hodin") { Text("Tref postupně 1, 2, …, 20. Volba pouze double / triple přijímá na číslech jen zvolený násobek, na konci vyžaduje bull 50. U libovolných zásahů stačí i outer bull 25. Násobek nepřeskakuje čísla. Správný zásah okamžitě posune další cíl, i uprostřed návštěvy.") }
            Section("Count Up") { Text("Zvolený počet kol (5 až 30) pro každého hráče, vždy tři šipky. Sčítají se všechny body. Nejvyšší skóre vítězí, shoda znamená remízu.") }
            Section("Boti a statistiky") { Text("Každá šipka bota vznikne simulací zásahu na terči. Úrovně 1–20 mají dlouhodobý cíl průměru a úspěšnosti double, jednotlivá kola se liší. Styl u těchto úrovní mění skóre, zavírání a stabilitu. Vlastní bot má nastavený průměr, úspěšnost double až do 100 %, stabilitu, nervy a taktiku. Styl u něj mění míření a stavbu zavření. Adaptive AI mezi zápasy zvolí úroveň podle posledních legů a v nastavení jde vypnout. Průměr X01 používá skutečně zapsaný počet šipek, včetně šipek před otevřením a při přehozu.") }
            Section("Kalibrace terče") {
                Text("Nastavení → Autoscore → Kalibrace terče.")
                Text("Namiř kameru tak, aby byl celý terč ve snímku. Kruh zezelená, jakmile pozná okraj. Čísla na terči sama určí segmenty a otočení.")
                Text("V zápasu zvol způsob zápisu Kamera. Ukáže se živý obraz a nová šipka se zapíše, jakmile zůstane v terči. Šipku, kterou kamera nezapsala, doplníš klepnutím na volný slot hodu nad obrazem: buď jako Mimo terč, nebo ji označíš na fotce. Telefon po kalibraci nepřemisťuj.")
                Text("Kde přesně hrot vězí v terči, hledá neuronová síť přímo v telefonu, obraz nikam neodchází. Když si není jistá, použije se odhad z tvaru šipky. Hod, kterým si není jistá, je ve slotu i v obraze oranžově. Špatně poznanou šipku opravíš klepnutím na její slot nad obrazem: nabídne pole hned vedle místa dopadu, stačí jedno klepnutí. Jinak na fotce posuneš křížek na hrot nebo pole vybereš na terči.")
                Text("Kde barvy terče nejdou poznat (šero, odlesk), najde terč druhá síť podle drátů na okraji.")
                Text("Sítě se učily na snímcích DeepDarts Dataset (W. McNally, P. Walters, K. Vats, A. Wong, J. McPhee; IEEE DataPort, doi:10.21227/05e7-xs69), licence CC BY 4.0.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("XP") {
                Text("Body dávají uložené tréninky a dokončené zápasy proti botovi nebo ověřenému online soupeři. Lokální zápas na jednom zařízení XP nepřiděluje.")
                NavigationLink("Za co dostávám XP") { XPInfoView() }
            }
        }
        .readableList()
        .navigationTitle("Jak hrát").navigationBarTitleDisplayMode(.inline)
    }
}

/// Za co se dává XP — jen zdroje bodů, bez křivky levelů.
struct XPInfoView: View {
    private var xp: MatchXPConfig { .standard }


    var body: some View {
        List {
            Section("Zápas — základ") {
                Label("+\(xp.playedXP) XP za odehraný zápas", systemImage: "flag.checkered")
                Label("+\(xp.completedXP) XP za dokončený zápas", systemImage: "checkmark.circle.fill")
                Label("+\(xp.winXP) XP výhra · +\(xp.drawXP) remíza · \(xp.lossXP) prohra", systemImage: "trophy.fill")
                Text("XP se připíše až po dokončení. Nedokončený a zrušený zápas nedá nic. Výsledková odměna je jen jedna a prohra se odečítá od ostatních XP.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Průměr na 3 šipky") {
                ForEach(xp.averageBands, id: \.label) { band in
                    Label("\(band.label) = +\(band.xp) XP", systemImage: "chart.line.uptrend.xyaxis")
                }
                Text("Jen v X01, od \(xp.fullAwardLegs) dokončených legů a aspoň \(xp.minimumAverageDarts) šipek.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Úspěšnost zavírání") {
                Label("0 % = 0 XP", systemImage: "percent")
                ForEach(xp.checkoutBands, id: \.label) { band in
                    Label("\(band.label) = +\(band.xp) XP", systemImage: "percent")
                }
                Text("Úspěšná zavření dělená pokusy o double. Bonus chce aspoň \(xp.fullAwardLegs) dokončené legy a \(xp.minimumCheckoutAttempts) pokusy.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Speciální bonusy") {
                Label("+\(xp.oneEightyXP) XP za 180 · max \(xp.oneEightyCap)", systemImage: "flame.fill")
                Label("+\(xp.highCheckoutXP) XP za zavření \(xp.highCheckoutMinimum)+ · max \(xp.highCheckoutCap)", systemImage: "flag.fill")
                Text("Jen skutečně zapsané hody a jen od \(xp.fullAwardLegs) dokončených legů. Kratší zápas má jen odehrání, dokončení a výsledek.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Ochrana před farmením") {
                Text("První \(xp.repeatFullCount) dokončené zápasy proti stejnému soupeři za 24 hodin mají 100 % XP. Čtvrtý a pátý 50 %. Šestý a každý další 0 %.")
                Text("Proti botovi se počítá \(Int((xp.botCoefficient * 100).rounded())) % XP, nejvýš \(xp.botDailyCap) zápasů denně, a jen když bot taky hodil.")
                Text("Lokální zápas, sólo a ghost XP nepřidělují. Plné XP jsou pro ověřený online zápas proti skutečnému hráči. Trénink má vlastní XP, ne zápasové.")
                Text("Podezřelý průběh, třeba rozbitý zápis nebo opakované výhry bez hodu soupeře, XP pozastaví. Samotný vysoký průměr nebo rychlá výhra podvod neznamená.")
                Text("Každý zápas má jedno id a XP se k němu zapíšou jen jednou, včetně důvodu a rozpisu. Obnovení obrazovky je nepřidá znovu.")
            }
            Section("Trénink") {
                Text("XP se započítá až po uložení dokončené hry, ve které padla aspoň jedna šipka. Restart, přerušení a prázdná hra nic nedají. Stejná hra se nezapočítá dvakrát.")
                Label("Základ 20 / 40 / 70 podle obtížnosti", systemImage: "slider.horizontal.3")
                Label("+30 za splnění", systemImage: "checkmark.circle.fill")
                Label("Až +20 podle přesnosti", systemImage: "scope")
                Label("+40 za nový rekord", systemImage: "medal.fill")
                Label("+15 při přesnosti aspoň 50 % nebo sérii 3 zásahů", systemImage: "flame.fill")
                Label("+50 u denní výzvy, +40 u týdenní", systemImage: "flag.fill")
                Text("U checkoutů je přesnost podíl zavřených pokusů. Skórovací hry bez cíle, třeba 501 Practice nebo High Score, přesnost nemají.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("Čtvrté a další dokončení stejné tréninkové hry v jeden den dají jen 10 % základu, bez bonusů. U pokročilé obtížnosti to znamená 4 XP.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .readableList()
        .navigationTitle("Za co dostávám XP")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Rozklad XP za právě dohraný zápas.
struct MatchXPBreakdownSheet: View {
    var breakdown: MatchXPBreakdown

    var body: some View {
        XPBreakdownSheet(
            title: "XP za zápas",
            accessibilityTotal: "\(breakdown.total) XP za zápas",
            footer: breakdown.explanation,
            lines: breakdown.lines.map {
                XPBreakdownRow(id: $0.id, title: $0.title, detail: $0.detail, symbol: $0.symbol, amount: $0.amount)
            },
            total: breakdown.total
        )
    }
}

/// Rozklad XP za právě dohraný trénink.
struct TrainingXPBreakdownSheet: View {
    var breakdown: TrainingXPBreakdown

    var body: some View {
        XPBreakdownSheet(
            title: "XP za trénink",
            accessibilityTotal: "\(breakdown.total) XP za trénink",
            footer: "Každý řádek je jedna složka odměny za tuhle hru.",
            lines: breakdown.lines.map {
                XPBreakdownRow(id: $0.id, title: $0.title, detail: $0.detail, symbol: $0.symbol, amount: $0.amount)
            },
            total: breakdown.total
        )
    }
}

struct XPBreakdownRow: Identifiable {
    var id: String
    var title: String
    var detail: String
    var symbol: String
    var amount: Int
    var signedText: String { amount > 0 ? "+\(amount)" : "\(amount)" }
}

/// Společné modalní okno s rozkladem XP.
struct XPBreakdownSheet: View {
    @Environment(\.dismiss) private var dismiss
    var title: String
    var accessibilityTotal: String
    var footer: String?
    var lines: [XPBreakdownRow]
    var total: Int

    var body: some View {
        NavigationStack {
            List {
                Section {
                    let tint = total >= 0 ? Theme.brand : Color.red
                    VStack(spacing: 14) {
                        Image(systemName: total >= 0 ? "bolt.fill" : "bolt.slash.fill")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.black)
                            .frame(width: 52, height: 52)
                            .background(tint, in: Circle())
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(total > 0 ? "+\(total)" : "\(total)")
                                .font(.system(size: 56, weight: .heavy))
                                .monospacedDigit()
                                .foregroundStyle(tint)
                                .contentTransition(.numericText())
                            Text("XP")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(tint.opacity(0.72))
                                .padding(.bottom, 6)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 4, trailing: 16))
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(accessibilityTotal)
                }
                if let footer {
                    Section {
                        Text(footer)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                Section("Rozklad") {
                    ForEach(lines) { line in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: line.symbol)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(line.amount >= 0 ? Theme.brand : Color.red)
                                .frame(width: 28, height: 28)
                                .background((line.amount >= 0 ? Theme.brand : Color.red).opacity(0.15), in: Circle())
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(line.title)
                                    .font(.body.weight(.semibold))
                                Text(line.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 8)
                            Text(line.signedText)
                                .font(.title3.weight(.bold).monospacedDigit())
                                .foregroundStyle(line.amount >= 0 ? Theme.brand : Color.red)
                        }
                        .padding(.vertical, 2)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("\(line.title), \(line.signedText) XP. \(line.detail)")
                    }
                }
                Section {
                    HStack {
                        Text("Celkem")
                            .font(.headline)
                        Spacer()
                        Text("\(total > 0 ? "+" : "")\(total) XP")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(total >= 0 ? Theme.brand : Color.red)
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hotovo") { dismiss() }
                        .tint(Theme.brand)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

/// Okno s vysvětlením XP. Stejný obsah jako v nastavení.
struct XPInfoSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            XPInfoView()
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Hotovo") { dismiss() }
                            .tint(Theme.brand)
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

#if DEBUG
#Preview("Nastavení") {
    NavigationStack { SettingsView() }.dartiqoPreview()
}
#Preview("Pravidla") {
    NavigationStack { RulesView() }.dartiqoPreview()
}
#Preview("XP") {
    NavigationStack { XPInfoView() }.dartiqoPreview()
}
#endif

/// Autoscore: kalibrace terče, jak dobře sedí a jak často kamera trefí hod.
struct CalibrationSettingsSection: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        Section {
            NavigationLink {
                BoardCalibrationView(initial: store.boardCalibration)
            } label: {
                HStack(spacing: 12) {
                    Label("Kalibrace terče", systemImage: "camera.viewfinder")
                    Spacer()
                    if store.boardMapper != nil, let quality = store.boardCalibration?.quality {
                        Text("\(Int((quality * 100).rounded())) %")
                            .font(.caption.monospacedDigit().weight(.bold))
                            .foregroundStyle(calibrationTint(quality))
                    } else {
                        Text(store.boardMapper != nil ? "Hotovo" : "Nenastaveno")
                            .font(.caption)
                            .foregroundStyle(store.boardMapper != nil ? Theme.mint : .secondary)
                    }
                }
            }
            if let calibration = store.boardCalibration, store.boardMapper != nil {
                if let quality = calibration.quality {
                    calibrationRow("Rozpoznání terče", systemImage: "scope", value: quality,
                                   detail: calibration.isManual == true ? "Ručně, shoda bodů" : "Automaticky z barev")
                } else {
                    HStack {
                        Label("Rozpoznání terče", systemImage: "scope")
                        Spacer()
                        Text(calibration.isManual == true ? "Ručně" : "Automaticky")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if let accuracy = store.cameraAccuracy {
                    calibrationRow("Úspěšnost hodů", systemImage: "target", value: accuracy.rate,
                                   detail: "Bez opravy, z posledních \(accuracy.count) hodů")
                } else if calibration.isCameraMapped {
                    HStack {
                        Label("Úspěšnost hodů", systemImage: "target")
                        Spacer()
                        Text("Zatím bez hodů")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if let date = calibration.calibratedAt {
                    HStack {
                        Label("Nastaveno", systemImage: "calendar")
                        Spacer()
                        Text(date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if store.boardCalibration?.isCameraMapped == true {
                HStack {
                    Label("Naučeno z oprav", systemImage: "brain")
                    Spacer()
                    Text("\(store.learnedCorrections)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                if store.learnedCorrections > 0 {
                    Button("Zapomenout opravy") { store.forgetLearning() }
                }
            }
            if store.boardCalibration != nil {
                Button("Vymazat kalibraci", role: .destructive) { store.clearBoardCalibration() }
            }
        } header: { Text("Autoscore") } footer: { Text("Kamera najde terč podle barev segmentů a uloží mapu. Když ho nenajde, nastavíš ho ručně pěti body. Rozpoznání ukazuje, jak dobře mapa sedí při uložení, úspěšnost hodů kolik hodů z kamery nebylo potřeba opravit. V zápase zvol zápis Kamera. Když hod opravíš klepnutím, mapa se z opravy doučí. Nová kalibrace začíná učení od nuly.") }
    }

    private func calibrationTint(_ value: Double) -> Color {
        value >= 0.75 ? Theme.mint : value >= 0.5 ? .orange : .red
    }

    /// Řádek s procentem a krátkým ukazatelem.
    private func calibrationRow(_ title: String, systemImage: String, value: Double, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(title, systemImage: systemImage)
                Spacer()
                Text("\(Int((value * 100).rounded())) %")
                    .font(.callout.monospacedDigit().weight(.bold))
                    .foregroundStyle(calibrationTint(value))
            }
            ProgressView(value: min(1, max(0, value)))
                .tint(calibrationTint(value))
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
