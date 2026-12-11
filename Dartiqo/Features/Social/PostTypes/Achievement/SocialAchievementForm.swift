import SwiftUI

/// Formulář druhu Úspěch: výběr tréninkového či kariérního úspěchu nebo osobního rekordu a jeho karta.
struct SocialAchievementForm: SocialPostTypeForm {
    @Binding var draft: SocialDraft
    @Binding var action: SocialComposerAction?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var picking = false
    /// Zvýší se při každém výběru (haptika).
    @State private var picks = 0

    init(draft: Binding<SocialDraft>, action: Binding<SocialComposerAction?>) {
        _draft = draft
        _action = action
    }

    static let dockItems: [SocialComposerDockItem] = [
        SocialComposerDockItem(action: .achievement, icon: "trophy.fill", title: "Úspěch") { $0.achievement != nil }
    ]

    static func isValid(_ draft: SocialDraft) -> Bool { draft.achievement != nil }

    static func placeholder(_ draft: SocialDraft) -> String { "Co k tomu řekneš?" }

    static func hasContent(_ draft: SocialDraft) -> Bool { draft.achievement != nil }

    var body: some View {
        Group {
            if let achievement = draft.achievement {
                SocialAchievementCard(achievement: achievement)
                    .padding(.top, 6)
                    .overlay(alignment: .topTrailing) {
                        SocialComposerRemoveButton { draft.achievement = nil }
                            .offset(x: 14, y: -14)
                    }
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.94, anchor: .top).combined(with: .opacity))
            } else {
                SocialComposerAddTile(icon: "trophy.fill", title: "Vybrat úspěch") { picking = true }
            }
        }
        .onChange(of: action) { _, new in handle(new) }
        .onAppear { handle(action) }
        .sensoryFeedback(.selection, trigger: picks)
        .sheet(isPresented: $picking) {
            SocialComposerPickerSheet(title: "Tvoje úspěchy", onClose: { picking = false }, detents: [.large]) {
                SocialAchievementPicker(selected: draft.achievement) { achievement in
                    draft.achievement = achievement
                    picks += 1
                    picking = false
                }
            }
        }
    }

    private func handle(_ action: SocialComposerAction?) {
        guard let action else { return }
        self.action = nil
        if action == .achievement { picking = true }
    }
}
