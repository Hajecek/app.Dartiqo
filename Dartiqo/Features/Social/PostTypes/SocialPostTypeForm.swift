import SwiftUI

/// Formulář jednoho druhu příspěvku pod textem v composeru.
/// Dostane `Binding<SocialDraft>` a akce z doku. Kostra (`SocialComposerView`)
/// drží autora, publikum, text s limitem, dok a odeslání.
protocol SocialPostTypeForm: View {
    /// Tlačítka formuláře ve společném doku.
    static var dockItems: [SocialComposerDockItem] { get }
    /// Jde příspěvek odeslat? Délku textu hlídá kostra.
    static func isValid(_ draft: SocialDraft) -> Bool
    /// Nápověda v prázdném textu.
    static func placeholder(_ draft: SocialDraft) -> String
    /// Má formulář přílohu? (Kostra podle toho zkrátí pole textu a ptá se před zahozením.)
    static func hasContent(_ draft: SocialDraft) -> Bool
}

extension SocialDraft {
    /// Text bez mezer na krajích.
    var trimmedBody: String { body.trimmingCharacters(in: .whitespacesAndNewlines) }
}
