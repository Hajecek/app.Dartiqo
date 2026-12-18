import SwiftUI

/// Fotka hráče vyplní svou plochu (výřez od hlavy dolů). Bez fotky nebo než se načte, ukáže se náhradní obsah.
/// Fotky jsou jen z volně licencovaného zdroje, autor je uvedený v detailu hráče (`FantasyPhotoCredit`).
struct FantasyPhotoFill<Placeholder: View>: View {
    var photo: FantasyPhoto?
    @ViewBuilder var placeholder: Placeholder

    var body: some View {
        Color.clear
            .overlay(alignment: .top) {
                if let url = photo.flatMap({ URL(string: $0.url) }) {
                    AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.2))) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        } else {
                            placeholder.frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                } else {
                    placeholder.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

/// Kulatá profilovka s okrajem v barvě kategorie; kdo fotku nemá, má dres s iniciálami, volné místo obrys s plusem.
struct FantasyFace: View {
    var name: String?
    var photo: FantasyPhoto?
    var color: Color
    var size: CGFloat

    var body: some View {
        Group {
            if photo == nil || name == nil {
                jersey
            } else {
                FantasyPhotoFill(photo: photo) { jersey.scaleEffect(0.7) }
                    .background(color.opacity(0.22))
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(color, lineWidth: 2))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var jersey: some View {
        FantasyJersey(name: name, shirt: color, ink: name == nil ? color : .black, width: size)
    }
}

/// Autor a licence fotky, povinné u volných licencí z Wikimedia Commons.
struct FantasyPhotoCredit: View {
    var photo: FantasyPhoto?

    var body: some View {
        if let photo, !photo.credit.isEmpty {
            Text("Foto: \(photo.credit), Wikimedia Commons")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}
