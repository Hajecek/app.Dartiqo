import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

/// Formulář údajů turnaje. Prázdné pole = údaj neznáme (nic se nedomýšlí).
struct TournamentFormFields: View {
    @Binding var form: TournamentForm
    var showsOrganizer = true
    private let model = TournamentHubModel.shared

    var body: some View {
        Section("Turnaj") {
            TextField("Název turnaje", text: text(\.title))
            Picker("Typ šipek", selection: Binding(get: { form.dartType ?? "UNKNOWN" }, set: { form.dartType = $0 })) {
                ForEach(TournamentDartType.allCases) { Text($0 == .unknown ? "Neuvedeno" : $0.title).tag($0.rawValue) }
            }
            Picker("Kategorie", selection: $form.category) {
                Text("Neuvedeno").tag(String?.none)
                ForEach(model.meta?.categories ?? []) { Text($0.label).tag(String?.some($0.key)) }
            }
            TextField("Formát hry (např. 501 DO, skupiny + pavouk)", text: text(\.gameFormat))
        }
        Section {
            optionalDate("Datum", \.startDate)
            optionalDate("Konec (vícedenní)", \.endDate)
            TextField("Začátek turnaje (HH:MM)", text: text(\.startTime))
                .keyboardType(.numbersAndPunctuation)
            TextField("Prezence od (HH:MM)", text: text(\.registrationTime))
                .keyboardType(.numbersAndPunctuation)
        } header: {
            Text("Kdy")
        } footer: {
            Text("Čas prezence není začátek turnaje. Když začátek nevíš, nech ho prázdný — ukáže se „Čas bude upřesněn“.")
        }
        Section("Kde") {
            Picker("Země", selection: $form.countryCode) {
                Text("Neuvedeno").tag(String?.none)
                ForEach(model.meta?.countries ?? [], id: \.code) { Text($0.name).tag(String?.some($0.code)) }
            }
            if !model.regions(for: form.countryCode).isEmpty {
                Picker("Kraj", selection: $form.region) {
                    Text("Neuvedeno").tag(String?.none)
                    ForEach(model.regions(for: form.countryCode), id: \.self) { Text($0).tag(String?.some($0)) }
                }
            }
            TextField("Město", text: text(\.city))
            TextField("Podnik / hala", text: text(\.venueName))
            TextField("Ulice a číslo", text: text(\.street))
            TextField("PSČ", text: text(\.postalCode))
        }
        Section("Startovné a kapacita") {
            HStack {
                TextField("Startovné", value: $form.entryFee, format: .number)
                    .keyboardType(.decimalPad)
                TextField("Měna", text: text(\.currency))
                    .textInputAutocapitalization(.characters)
                    .frame(width: 70)
            }
            TextField("Max. hráčů", value: $form.maxPlayers, format: .number)
                .keyboardType(.numberPad)
            TextField("Ceny", text: text(\.prizeMoney))
        }
        Section("Odkazy a kontakt") {
            if showsOrganizer {
                TextField("Pořadatel", text: text(\.organizerName))
            }
            TextField("Odkaz na registraci", text: text(\.registrationUrl))
                .keyboardType(.URL).textInputAutocapitalization(.never)
            TextField("Web nebo událost", text: text(\.websiteUrl))
                .keyboardType(.URL).textInputAutocapitalization(.never)
            TextField("Veřejný kontakt pořadatele", text: text(\.contactPublic))
        }
        Section("Popis") {
            TextField("Popis", text: text(\.description), axis: .vertical).lineLimit(3...8)
            TextField("Pravidla", text: text(\.rules), axis: .vertical).lineLimit(2...8)
        }
    }

    private func text(_ key: WritableKeyPath<TournamentForm, String?>) -> Binding<String> {
        Binding(get: { form[keyPath: key] ?? "" }, set: { form[keyPath: key] = $0.isEmpty ? nil : $0 })
    }

    @ViewBuilder private func optionalDate(_ title: String, _ key: WritableKeyPath<TournamentForm, String?>) -> some View {
        let value = form[keyPath: key].flatMap(HubFormat.day)
        if let value {
            HStack {
                DatePicker(title, selection: Binding(get: { value }, set: { form[keyPath: key] = HubFormat.isoDay($0) }), displayedComponents: .date)
                    .environment(\.locale, Locale(identifier: "cs_CZ"))
                Button("Smazat", systemImage: "xmark.circle.fill") { form[keyPath: key] = nil }
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.secondary)
                    .buttonStyle(.plain)
            }
        } else {
            Button("\(title): doplnit") { form[keyPath: key] = HubFormat.isoDay(.now) }
        }
    }
}

/// Přidání turnaje: AI Poster Scan (fotka, screenshot, PDF), odkaz na akci, nebo ruční vyplnění.
/// Výsledek vždy zkontroluje hráč a pak tým Dartiqo; nic se nezveřejní bez data, místa a zdroje.
struct TournamentSubmitView: View {
    enum Start { case scan, link, manual }
    var start: Start

    private let model = TournamentHubModel.shared
    @Environment(\.dismiss) private var dismiss
    @State private var stage: Stage = .pick
    @State private var form = TournamentForm()
    @State private var posterToken: String?
    @State private var candidates: [TournamentForm] = []
    @State private var notice: String?
    @State private var busy = false
    @State private var error: String?
    @State private var url = ""
    @State private var photo: PhotosPickerItem?
    @State private var importingPDF = false
    @State private var showCamera = false
    @State private var result: TournamentSubmitResult?

    enum Stage { case pick, form, done }

    var body: some View {
        NavigationStack {
            Group {
                switch stage {
                case .pick: picker
                case .form: formView
                case .done: done
                }
            }
            .navigationTitle(stage == .form ? "Zkontroluj údaje" : "Přidat turnaj")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { dismiss() } }
                if stage == .form {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Odeslat") { Task { await submit() } }
                            .disabled(!form.isSubmittable || busy)
                    }
                }
            }
        }
        .task { if start == .manual { stage = .form } }
        .onChange(of: photo) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    await scan(data, filename: "plakat.jpg", mime: "image/jpeg")
                }
            }
        }
        .fileImporter(isPresented: $importingPDF, allowedContentTypes: [.pdf, .image]) { r in
            guard case .success(let fileURL) = r else { return }
            let access = fileURL.startAccessingSecurityScopedResource()
            defer { if access { fileURL.stopAccessingSecurityScopedResource() } }
            guard let data = try? Data(contentsOf: fileURL) else { error = "Soubor se nepodařilo otevřít."; return }
            let isPDF = fileURL.pathExtension.lowercased() == "pdf"
            Task { await scan(data, filename: fileURL.lastPathComponent, mime: isPDF ? "application/pdf" : "image/jpeg") }
        }
        .fullScreenCover(isPresented: $showCamera) {
            TournamentCameraPicker { image in
                showCamera = false
                if let data = image?.jpegData(compressionQuality: 0.85) {
                    Task { await scan(data, filename: "plakat.jpg", mime: "image/jpeg") }
                }
            }
            .ignoresSafeArea()
        }
    }

    private var picker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if start == .link {
                    linkBlock
                    scanBlock
                } else {
                    scanBlock
                    linkBlock
                }
                Button { stage = .form } label: {
                    Label("Vyplnit ručně", systemImage: "square.and.pencil").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                if let error {
                    Text(error).font(.subheadline).foregroundStyle(Theme.negative)
                }
                if busy {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Čtu údaje… Může to trvat až minutu.").font(.subheadline).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(16)
            .disabled(busy)
        }
        .screen()
    }

    private var scanBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("AI Poster Scan", systemImage: "doc.viewfinder").labelStyle(BlockLabelStyle()).font(.headline)
            Text("Vyfoť plakát nebo nahraj screenshot či PDF. Údaje předvyplníme a ty je zkontroluješ.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 10) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button { showCamera = true } label: {
                        Label("Vyfotit", systemImage: "camera").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                PhotosPicker(selection: $photo, matching: .images) {
                    Label("Fotka", systemImage: "photo").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                Button { importingPDF = true } label: {
                    Label("PDF", systemImage: "doc").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .tint(Theme.accent)
        }
        .surface()
    }

    private var linkBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Odkaz na akci", systemImage: "link").labelStyle(BlockLabelStyle()).font(.headline)
            Text("Web pořadatele nebo veřejná stránka akce. Facebook bez přihlášení číst nejde — tam pomůže screenshot.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack {
                TextField("https://…", text: $url)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                Button("Načíst") { Task { await importLink() } }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    .disabled(URL(string: url)?.host == nil)
            }
        }
        .surface()
    }

    private var formView: some View {
        Form {
            if let notice {
                Section { Label(notice, systemImage: "info.circle").font(.subheadline) }
            }
            if candidates.count > 1 {
                Section("Na stránce je víc turnajů") {
                    Picker("Turnaj", selection: Binding(get: { candidates.firstIndex(of: form) ?? 0 }, set: { form = candidates[$0] })) {
                        ForEach(candidates.indices, id: \.self) { i in
                            Text([candidates[i].title, candidates[i].startDate].compactMap { $0 }.joined(separator: " · ")).tag(i)
                        }
                    }
                }
            }
            TournamentFormFields(form: $form)
            Section {
                if let error { Text(error).foregroundStyle(Theme.negative) }
                Button {
                    Task { await submit() }
                } label: {
                    if busy { ProgressView().frame(maxWidth: .infinity) } else { Text("Odeslat ke kontrole").frame(maxWidth: .infinity) }
                }
                .disabled(!form.isSubmittable || busy)
            } footer: {
                Text("Vyplň aspoň název, datum a město. Turnaj po kontrole zveřejníme.")
            }
        }
    }

    private var done: some View {
        VStack(spacing: 16) {
            Image(systemName: result?.status == "duplicate" ? "doc.on.doc.fill" : "checkmark.seal.fill")
                .font(.system(size: 56))
                .foregroundStyle(Theme.positive)
            Text(result?.message ?? "Odesláno.")
                .font(.headline)
                .multilineTextAlignment(.center)
            if let id = result?.tournamentId, !id.isEmpty, result?.status != "pending_review" {
                NavigationLink("Otevřít turnaj") { TournamentDetailView(id: id) }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
            }
            Button("Hotovo") { dismiss() }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Akce

    private func scan(_ data: Data, filename: String, mime: String) async {
        guard let api = model.api else { return }
        var data = data
        if mime != "application/pdf" {
            guard let jpeg = Self.jpeg(data) else { error = "Obrázek se nepodařilo přečíst."; return }
            data = jpeg
        }
        guard data.count <= 10 * 1024 * 1024 else { error = "Soubor je větší než 10 MB."; return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            let r = try await api.scan(file: data, filename: filename, mime: mime)
            form = r.facts
            posterToken = r.posterToken
            candidates = []
            notice = r.notice
            stage = .form
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// Libovolný obrázek (i HEIC) → JPEG, delší strana nejvýš 2400 px.
    static func jpeg(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, 2400 / max(longest, 1))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        return resized.jpegData(compressionQuality: 0.85)
    }

    private func importLink() async {
        guard let api = model.api else { return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            let r = try await api.importURL(url.trimmingCharacters(in: .whitespaces))
            form = r.facts
            candidates = r.candidates ?? []
            notice = r.notice
            stage = .form
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func submit() async {
        guard let api = model.api else { return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            result = try await api.submit(form, posterToken: posterToken)
            stage = .done
            await model.loadMine()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

/// Fotoaparát pro sken plakátu.
struct TournamentCameraPicker: UIViewControllerRepresentable {
    var onPick: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let vc = UIImagePickerController()
        vc.sourceType = .camera
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onPick: (UIImage?) -> Void
        init(onPick: @escaping (UIImage?) -> Void) { self.onPick = onPick }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onPick(info[.originalImage] as? UIImage)
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { onPick(nil) }
    }
}
