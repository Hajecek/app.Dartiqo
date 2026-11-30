import SwiftUI

/// Fotka hráče v kariéře. Ty = tvoje fotka z profilu Dartiqo, skutečný hráč PDC = fotka z Wikimedia Commons
/// (volná licence, autor je u profilu hráče), jinak kolečko s iniciálami. Žádné vymyšlené obličeje.
struct CareerAvatar: View {
    var name: String
    var photo: String?
    var isUser = false
    var size: CGFloat = 36

    @EnvironmentObject private var store: AppStore

    var body: some View {
        Group {
            if isUser, let data = store.profile?.photoJPEG, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else if let photo, let url = URL(string: photo) {
                AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.2))) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        initials
                    }
                }
            } else {
                initials
            }
        }
        .frame(width: size, height: size, alignment: .top)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(isUser ? Theme.accentFill : Color.white.opacity(0.08), lineWidth: isUser ? 2 : 0.5))
        .accessibilityHidden(true)
    }

    private var initials: some View {
        let parts = name.split(separator: " ")
        let text = ((parts.first?.prefix(1) ?? "") + (parts.count > 1 ? parts.last!.prefix(1) : "")).uppercased()
        return ZStack {
            Circle().fill(Color(hue: hue, saturation: 0.35, brightness: 0.38))
            Text(text)
                .font(.system(size: size * 0.38, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
        }
    }

    /// Stálá barva podle jména (stejný hráč má vždy stejnou barvu).
    private var hue: Double {
        let sum = name.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
        return Double(sum % 360) / 360
    }
}

extension CareerPlayerRef {
    func avatar(size: CGFloat = 36) -> CareerAvatar {
        CareerAvatar(name: name, photo: photo, isUser: isMe, size: size)
    }
}
