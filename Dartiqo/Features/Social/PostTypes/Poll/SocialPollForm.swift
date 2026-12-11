import SwiftUI

/// Formulář druhu Anketa: otázka je text v kostře, odpovědi skládá dnešní `SocialPollBuilder`.
/// Hotová anketa se ukáže jako ve feedu, Upravit znovu otevře panel.
struct SocialPollForm: SocialPostTypeForm {
    @Binding var draft: SocialDraft
    @Binding var action: SocialComposerAction?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var building = false

    init(draft: Binding<SocialDraft>, action: Binding<SocialComposerAction?>) {
        _draft = draft
        _action = action
    }

    static let dockItems: [SocialComposerDockItem] = [
        SocialComposerDockItem(action: .poll, icon: "chart.bar.xaxis", title: "Anketa") { $0.poll != nil }
    ]

    static func isValid(_ draft: SocialDraft) -> Bool {
        !draft.trimmedBody.isEmpty && draft.poll?.isValid == true
    }

    static func placeholder(_ draft: SocialDraft) -> String { "Na co se chceš zeptat?" }

    static func hasContent(_ draft: SocialDraft) -> Bool { draft.poll != nil }

    var body: some View {
        Group {
            if let poll = draft.poll {
                preview(poll)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.94, anchor: .top).combined(with: .opacity))
            } else {
                SocialComposerAddTile(icon: "chart.bar.xaxis", title: "Sestavit anketu") { building = true }
            }
        }
        .onChange(of: action) { _, new in handle(new) }
        .onAppear { handle(action) }
        .sheet(isPresented: $building) {
            SocialPollBuilder(question: draft.trimmedBody, draft: draft.poll ?? SocialPollDraft()) { question, poll in
                draft.body = question
                draft.poll = poll
            }
            .presentationDragIndicator(.visible)
            .presentationBackground(Color(white: 0.04))
        }
    }

    private func handle(_ action: SocialComposerAction?) {
        guard let action else { return }
        self.action = nil
        if action == .poll { building = true }
    }

    private func preview(_ poll: SocialPollDraft) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SocialPollDraftPreview(question: nil, draft: poll)
                .contentShape(Rectangle())
                .onTapGesture { building = true }
            HStack(spacing: 8) {
                Button {
                    building = true
                } label: {
                    Label("Upravit anketu", systemImage: "pencil")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(SocialPollStyle.fill, in: Capsule())
                }
                .buttonStyle(SocialTileStyle())
                Button {
                    draft.poll = nil
                } label: {
                    Label("Odebrat", systemImage: "trash")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(.white.opacity(0.08), in: Capsule())
                }
                .buttonStyle(SocialTileStyle())
            }
        }
    }
}
