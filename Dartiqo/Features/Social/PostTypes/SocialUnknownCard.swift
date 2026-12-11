import SwiftUI

/// Obsah příspěvku druhu, který tahle verze appky nezná (novější server).
/// Tlačítko do App Store jen když je známé id appky; v konfiguraci zatím není.
struct SocialUnknownCard: View {
    var kind: SocialPostKind
    /// Id appky v App Store (`itms-apps://`). Bez id se tlačítko neukáže.
    var appStoreID: String? = nil
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .frame(width: 56, height: 56)
                .background(Theme.brand.opacity(0.14), in: Circle())
            Text("Tenhle příspěvek potřebuje novější Dartiqo")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            if let appStoreID, let url = URL(string: "itms-apps://apps.apple.com/app/id\(appStoreID)") {
                Button("Aktualizovat v App Store", systemImage: "arrow.down.app") { openURL(url) }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16)
                    .frame(height: 40)
                    .background(Theme.brand, in: Capsule())
                    .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .padding(.horizontal, 16)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.white.opacity(0.08))
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Neznámý druh") {
    SocialUnknownCard(kind: .unknown("quiz"))
        .padding()
        .background(.black)
}
