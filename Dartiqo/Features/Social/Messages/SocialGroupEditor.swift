import PhotosUI
import SwiftUI

/// Úprava skupiny vyvolaná z menu chatu nebo ze stránky skupiny.
enum SocialGroupEdit: Hashable {
    case addMembers, rename, photo, removePhoto
}

extension View {
    /// Přidání členů, přejmenování a fotka skupiny na jednom místě (chat i stránka skupiny).
    /// Nastav `edit` a modifikátor otevře výběr přátel, pole pro název nebo galerii; výsledek ze serveru
    /// pošle do `onChanged`. Co smí kdo měnit, hlídá server (správce skupiny).
    func socialGroupEditor(conversationId: String?, group: SocialGroupInfo?, edit: Binding<SocialGroupEdit?>,
                           onChanged: @escaping (SocialConversation) -> Void) -> some View {
        modifier(SocialGroupEditor(conversationId: conversationId, group: group, edit: edit, onChanged: onChanged))
    }
}

private struct SocialGroupEditor: ViewModifier {
    let conversationId: String?
    let group: SocialGroupInfo?
    @Binding var edit: SocialGroupEdit?
    var onChanged: (SocialConversation) -> Void

    @State private var adding = false
    @State private var renaming = false
    @State private var newTitle = ""
    @State private var picking = false
    @State private var photoItem: PhotosPickerItem?
    @State private var uploading = false
    @State private var error: String?
    @State private var donePulse = 0

    func body(content: Content) -> some View {
        content
            .onChange(of: edit) { _, value in
                guard let value else { return }
                edit = nil
                switch value {
                case .addMembers: adding = true
                case .rename:
                    newTitle = group?.title ?? ""
                    renaming = true
                case .photo: picking = true
                case .removePhoto: Task { await removePhoto() }
                }
            }
            .steadySheet(isPresented: $adding) {
                SocialFriendPickerSheet(title: "Přidat členy", confirm: "Přidat",
                                        excluded: Set(group?.members.map(\.id) ?? []),
                                        limit: max(0, (group?.maxMembers ?? 32) - (group?.memberCount ?? 0))) { picked in
                    await addMembers(picked)
                }
            }
            .alert("Přejmenovat skupinu", isPresented: $renaming) {
                TextField("Název skupiny", text: $newTitle)
                Button("Uložit") { Task { await rename() } }
                Button("Zrušit", role: .cancel) {}
            } message: {
                Text("Nový název uvidí všichni členové.")
            }
            .photosPicker(isPresented: $picking, selection: $photoItem, matching: .images)
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                photoItem = nil
                Task { await upload(item) }
            }
            .overlay(alignment: .top) {
                if uploading {
                    HStack(spacing: 8) {
                        ProgressView().tint(.white).controlSize(.small)
                        Text("Ukládám fotku skupiny…")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(.black.opacity(0.75), in: Capsule())
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .accessibilityElement(children: .combine)
                }
            }
            .animation(.snappy, value: uploading)
            .alert("Skupinu se nepodařilo upravit", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(error ?? "")
            }
            .sensoryFeedback(.success, trigger: donePulse)
    }

    private var api: SocialAPI? { SocialAPI() }

    private func addMembers(_ picked: [SocialAuthor]) async -> String? {
        guard let api, let conversationId else { return "Nejsi přihlášený." }
        do {
            onChanged(try await api.addGroupMembers(conversationId, members: picked.map(\.publicId)))
            donePulse += 1
            return nil
        } catch {
            return Self.message(error)
        }
    }

    private func rename() async {
        let title = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let api, let conversationId, !title.isEmpty, title != group?.title else { return }
        await run { try await api.renameGroup(conversationId, title: title) }
    }

    private func upload(_ item: PhotosPickerItem) async {
        guard let api, let conversationId else { return }
        uploading = true
        defer { uploading = false }
        guard let raw = try? await item.loadTransferable(type: Data.self), let photo = await SocialMediaPrep.photo(raw) else {
            error = "Fotku se nepodařilo načíst."
            return
        }
        await run { try await api.setGroupAvatar(conversationId, photo: photo) }
    }

    private func removePhoto() async {
        guard let api, let conversationId else { return }
        await run { try await api.removeGroupAvatar(conversationId) }
    }

    private func run(_ action: () async throws -> SocialConversation) async {
        do {
            onChanged(try await action())
            donePulse += 1
        } catch {
            self.error = Self.message(error)
        }
    }

    private static func message(_ error: Error) -> String {
        (error as? SocialHTTPError)?.message ?? error.localizedDescription
    }
}

/// Položky úprav skupiny do menu (chat ⋯, stránka skupiny). Jen pro správce; ostatním nic.
struct SocialGroupEditMenuItems: View {
    let group: SocialGroupInfo?
    @Binding var edit: SocialGroupEdit?

    var body: some View {
        if let group, group.isAdmin {
            if group.memberCount < group.maxMembers {
                Button("Přidat členy", systemImage: "person.badge.plus") { edit = .addMembers }
            }
            Button("Přejmenovat skupinu", systemImage: "pencil") { edit = .rename }
            if group.avatar == nil {
                Button("Nastavit fotku skupiny", systemImage: "photo") { edit = .photo }
            } else {
                Menu("Fotka skupiny", systemImage: "photo") {
                    Button("Vybrat novou fotku", systemImage: "photo.on.rectangle") { edit = .photo }
                    Button("Odebrat fotku", systemImage: "trash", role: .destructive) { edit = .removePhoto }
                }
            }
        }
    }
}
