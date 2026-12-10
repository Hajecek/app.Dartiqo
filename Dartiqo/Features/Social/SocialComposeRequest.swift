import SwiftUI

/// Žádost o nový příspěvek z + ve spodním menu. Feed ji převezme a otevře composer.
struct SocialComposeRequest: Equatable {
    let id = UUID()
    /// S čím composer rovnou začne (nil = jen text).
    var start: SocialComposerView.Start?
}
