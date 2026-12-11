import SwiftUI

/// Žádost o nový příspěvek z panelu typů (Přidat ve spodním menu). Feed ji převezme a otevře composer.
struct SocialComposeRequest: Equatable {
    let id = UUID()
    /// Druh vybraný na panelu (nil = Příspěvek).
    var start: SocialPostKind?
    /// Uložený koncept, ve kterém se pokračuje (druh je pak `draft.kind`).
    var draft: SocialSavedDraft?
}
