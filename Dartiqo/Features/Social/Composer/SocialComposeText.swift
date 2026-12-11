import SwiftUI

/// Text v composeru: zvýraznění `@handle` a `#tag` a rozepsaná zmínka u kurzoru.
/// Pravidla jsou stejná jako na serveru (`SocialText.php`).
enum SocialComposeText {
    /// `@handle`: 3–24 znaků a–z, 0–9, _, před @ nesmí být písmeno, číslice, _ ani tečka.
    private static let mention = try! NSRegularExpression(pattern: "(?<![\\p{L}\\p{N}_.])@[a-z0-9_]{3,24}", options: [.caseInsensitive])
    /// `#tag`: 1–40 písmen, číslic nebo _.
    private static let hashtag = try! NSRegularExpression(pattern: "(?<![\\p{L}\\p{N}_])#[\\p{L}\\p{N}_]{1,40}")

    /// Rozsahy zmínek a tagů v textu.
    static func tokenRanges(in text: String) -> [Range<String.Index>] {
        let whole = NSRange(text.startIndex..., in: text)
        return (mention.matches(in: text, range: whole) + hashtag.matches(in: text, range: whole))
            .compactMap { Range($0.range, in: text) }
    }

    /// Obarví text: zmínky a tagy `Theme.brand`, zbytek bíle. Jiné formátování (tučné apod.) zahodí,
    /// příspěvek je čistý text.
    static func highlight(_ text: inout AttributedString) {
        let plain = String(text.characters)
        text.setAttributes(AttributeContainer().foregroundColor(.white))
        for range in tokenRanges(in: plain) {
            guard let attributed = Range(range, in: text) else { continue }
            text[attributed].foregroundColor = Theme.brand
        }
    }

    /// Text příspěvku s odkazy: `@handle` jen když je v `mentions` (na profil), `#tag` vždy (na feed s tagem).
    /// Odkazy mají barvu `Theme.brand`, zbytek textu zůstává bez barvy (bere ji z karty).
    static func linked(_ text: String, mentions: [SocialMention]) -> AttributedString {
        var result = AttributedString(text)
        let whole = NSRange(text.startIndex..., in: text)
        let known = Dictionary(mentions.map { ($0.handle.lowercased(), $0) }, uniquingKeysWith: { first, _ in first })
        for match in mention.matches(in: text, range: whole) {
            guard let range = Range(match.range, in: text), let target = Range(range, in: result) else { continue }
            guard let found = known[text[range].dropFirst().lowercased()], let url = SocialLink.user(found.publicId).url else { continue }
            SocialLink.remember(handle: found.handle, publicId: found.publicId)
            result[target].link = url
            result[target].foregroundColor = Theme.brand
        }
        for match in hashtag.matches(in: text, range: whole) {
            guard let range = Range(match.range, in: text), let target = Range(range, in: result),
                  let url = SocialLink.tag(String(text[range].dropFirst())).url else { continue }
            result[target].link = url
            result[target].foregroundColor = Theme.brand
        }
        return result
    }

    /// Rozepsaná zmínka těsně před kurzorem: rozsah od `@` po kurzor a dotaz bez `@`.
    static func mentionToken(in text: AttributedString, selection: AttributedTextSelection) -> (range: Range<AttributedString.Index>, query: String)? {
        guard case .insertionPoint(let cursor) = selection.indices(in: text) else { return nil }
        let characters = text.characters
        var index = cursor
        var query = ""
        while index > characters.startIndex {
            let previous = characters.index(before: index)
            let character = characters[previous]
            if character == "@" {
                // Před @ musí být začátek nebo mezera (jinak je to e-mail apod.).
                if previous > characters.startIndex {
                    let before = characters[characters.index(before: previous)]
                    guard before.isWhitespace || before.isPunctuation && before != "." && before != "_" else { return nil }
                }
                guard !query.isEmpty, query.count <= 24 else { return nil }
                return (previous..<cursor, query)
            }
            guard character.isASCII, character.isLetter || character.isNumber || character == "_" else { return nil }
            query.insert(character, at: query.startIndex)
            index = previous
        }
        return nil
    }
}

/// Pole textu v composeru. `TextEditor` nad `AttributedString` (iOS 26), aby šly zmínky a tagy
/// obarvit přímo při psaní. Ven jde čistý text do `body`.
struct SocialComposeEditor: View {
    @Binding var text: AttributedString
    @Binding var selection: AttributedTextSelection
    @Binding var plainText: String
    let placeholder: String
    let font: Font
    let minHeight: CGFloat
    var focus: FocusState<Bool>.Binding

    var body: some View {
        TextEditor(text: $text, selection: $selection)
            .font(font)
            .focused(focus)
            .tint(Theme.brand)
            .foregroundStyle(.white)
            .scrollContentBackground(.hidden)
            .scrollDisabled(true)
            .frame(minHeight: minHeight, alignment: .topLeading)
            .fixedSize(horizontal: false, vertical: true)
            // TextEditor má vlastní okraje (5 pt do strany, 8 pt shora): text začne v řadě se jménem.
            .padding(.horizontal, -5)
            .padding(.top, -8)
            .overlay(alignment: .topLeading) {
                if text.characters.isEmpty {
                    Text(placeholder)
                        .font(font)
                        .foregroundStyle(.white.opacity(0.35))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .onChange(of: text) { _, new in
                let plain = String(new.characters)
                if plainText != plain { plainText = plain }
                var highlighted = new
                SocialComposeText.highlight(&highlighted)
                // Jen když se barvy liší, jinak by se změna točila dokola.
                if highlighted != new {
                    text.transform(updating: &selection) { SocialComposeText.highlight(&$0) }
                }
            }
    }
}
