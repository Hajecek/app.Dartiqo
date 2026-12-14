import SwiftUI
import UIKit

// MARK: - Model

/// Formát fotek příspěvku. Platí pro všechny fotky v příspěvku, aby karusel ve feedu měl jednu výšku.
enum SocialPhotoFormat: String, CaseIterable, Identifiable {
    case original, square, portrait, landscape

    var id: Self { self }

    var title: String {
        switch self {
        case .original: "Originál"
        case .square: "1:1"
        case .portrait: "4:5"
        case .landscape: "16:9"
        }
    }

    var icon: String {
        switch self {
        case .original: "photo"
        case .square: "square"
        case .portrait: "rectangle.portrait"
        case .landscape: "rectangle"
        }
    }

    /// Poměr šířka/výška. Originál drží poměr fotky v mezích, které feed umí ukázat (4:5 až 1,91:1),
    /// takže vysoká fotka z telefonu nezabere celou obrazovku.
    func ratio(for size: CGSize) -> CGFloat {
        switch self {
        case .original:
            guard size.width > 0, size.height > 0 else { return 1 }
            return min(max(size.width / size.height, 4 / 5), 1.91)
        case .square: return 1
        case .portrait: return 4 / 5
        case .landscape: return 16 / 9
        }
    }
}

/// Úprava jedné fotky: přiblížení (1 = vyplní rámeček), posun (zlomek šířky rámečku) a otočení ve stupních.
struct SocialPhotoEdit: Equatable {
    var zoom: CGFloat = 1
    var offset: CGPoint = .zero
    var angle: Double = 0
}

/// Fotka v editoru: zdroj (neořezaný) a její úprava. `id` je id položky v pásu médií.
struct SocialEditablePhoto: Identifiable, Equatable {
    let id: UUID
    let source: UIImage
    var edit = SocialPhotoEdit()
}

// MARK: - Geometrie a vykreslení

nonisolated enum SocialPhotoGeometry {
    /// Nejvyšší přiblížení vůči nejmenšímu možnému.
    static let maxZoomFactor: CGFloat = 6

    /// Měřítko, při kterém neotočená fotka právě vyplní rámeček.
    static func base(_ image: CGSize, frame: CGSize) -> CGFloat {
        max(frame.width / max(image.width, 1), frame.height / max(image.height, 1))
    }

    /// Úprava, při které fotka pořád celá kryje rámeček: dorovná přiblížení a posun.
    /// Rámeček se počítá v jednotkách šířky (šířka 1), stejně jako posun.
    static func clamped(_ edit: SocialPhotoEdit, image: CGSize, ratio: CGFloat) -> SocialPhotoEdit {
        let frame = CGSize(width: 1, height: 1 / ratio)
        let radians = edit.angle * .pi / 180
        let cosine = abs(cos(radians)), sine = abs(sin(radians))
        // Obrys otočeného rámečku v souřadnicích fotky.
        let needW = frame.width * cosine + frame.height * sine
        let needH = frame.width * sine + frame.height * cosine
        let base = base(image, frame: frame)
        let minZoom = max(needW / (image.width * base), needH / (image.height * base))

        var out = edit
        out.zoom = min(max(edit.zoom, minZoom), minZoom * maxZoomFactor)
        let shownW = image.width * base * out.zoom
        let shownH = image.height * base * out.zoom

        // Posun převedený do os fotky, tam se omezí, a zpátky.
        let x = edit.offset.x * cos(-radians) - edit.offset.y * sin(-radians)
        let y = edit.offset.x * sin(-radians) + edit.offset.y * cos(-radians)
        let limitX = max(0, (shownW - needW) / 2)
        let limitY = max(0, (shownH - needH) / 2)
        let cx = min(max(x, -limitX), limitX)
        let cy = min(max(y, -limitY), limitY)
        out.offset = CGPoint(
            x: cx * cos(radians) - cy * sin(radians),
            y: cx * sin(radians) + cy * cos(radians)
        )
        return out
    }

    /// Vykreslí výřez do JPEGu (delší strana nejvýš `maxSide`, bez zvětšování nad zdroj).
    static func render(_ image: UIImage, edit: SocialPhotoEdit, ratio: CGFloat, maxSide: CGFloat = 2048) -> Data? {
        let frame = CGSize(width: 1, height: 1 / ratio)
        let base = base(image.size, frame: frame)
        // Kolik bodů zdroje padne na šířku rámečku; víc pixelů nemá smysl.
        let sourceAcross = 1 / (base * edit.zoom)
        let widthLimit = ratio >= 1 ? maxSide : maxSide * ratio
        let outW = max(320, min(widthLimit, sourceAcross * image.scale)).rounded()
        let outH = (outW / ratio).rounded()

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let rendered = UIGraphicsImageRenderer(size: CGSize(width: outW, height: outH), format: format).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(x: 0, y: 0, width: outW, height: outH))
            let cg = context.cgContext
            cg.translateBy(x: outW / 2 + edit.offset.x * outW, y: outH / 2 + edit.offset.y * outW)
            cg.rotate(by: edit.angle * .pi / 180)
            let shownW = image.size.width * base * edit.zoom * outW
            let shownH = image.size.height * base * edit.zoom * outW
            image.draw(in: CGRect(x: -shownW / 2, y: -shownH / 2, width: shownW, height: shownH))
        }
        return rendered.jpegData(compressionQuality: 0.85)
    }
}

// MARK: - Editor

/// Úprava fotek před zveřejněním: společný formát, u každé fotky posun, přiblížení a otočení.
struct SocialPhotoEditor: View {
    @State var photos: [SocialEditablePhoto]
    @State var format: SocialPhotoFormat
    @State var selection: UUID
    /// Hotové fotky (JPEG) v pořadí `photos`, s formátem a úpravami.
    var onDone: (_ photos: [SocialEditablePhoto], _ format: SocialPhotoFormat, _ rendered: [UUID: Data]) -> Void
    var onCancel: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drag: CGSize = .zero
    @State private var magnify: CGFloat = 1
    @State private var rotate: Angle = .zero
    @State private var dragging = false
    @State private var magnifying = false
    @State private var rotating = false
    @State private var saving = false

    private var index: Int { photos.firstIndex { $0.id == selection } ?? 0 }
    private var current: SocialEditablePhoto { photos[index] }
    /// Originál bere poměr z první fotky, aby měl karusel všude stejný rámeček.
    private var ratio: CGFloat { format.ratio(for: photos.first?.source.size ?? .zero) }
    private var interacting: Bool { dragging || magnifying || rotating }

    var body: some View {
        VStack(spacing: 0) {
            header
            GeometryReader { proxy in
                canvas(in: proxy.size)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            controls
        }
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .sensoryFeedback(.selection, trigger: format)
    }

    // MARK: Hlavička

    private var header: some View {
        HStack {
            Button("Zrušit", action: onCancel)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
                .frame(minHeight: 44)
            Spacer()
            Text(photos.count > 1 ? "Fotka \(index + 1) z \(photos.count)" : "Upravit fotku")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
            Spacer()
            Button(action: finish) {
                Group {
                    if saving {
                        ProgressView().tint(.black)
                    } else {
                        Text("Hotovo")
                    }
                }
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(.black)
                .padding(.horizontal, 16)
                .frame(minWidth: 84, minHeight: 36)
                .background(Theme.brand, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(saving)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    // MARK: Plátno

    private func frameSize(in space: CGSize) -> CGSize {
        let width = min(space.width, space.height * ratio)
        return CGSize(width: width, height: width / ratio)
    }

    /// Úprava se započtenými gesty, která právě běží.
    private var live: SocialPhotoEdit {
        var edit = current.edit
        edit.zoom *= magnify
        edit.angle += rotate.degrees
        return edit
    }

    private func canvas(in space: CGSize) -> some View {
        let frame = frameSize(in: space)
        let edit = live
        let base = SocialPhotoGeometry.base(current.source.size, frame: frame)
        let shown = CGSize(width: current.source.size.width * base * edit.zoom,
                           height: current.source.size.height * base * edit.zoom)
        let offset = CGSize(width: edit.offset.x * frame.width + drag.width,
                            height: edit.offset.y * frame.width + drag.height)

        return ZStack {
            Image(uiImage: current.source)
                .resizable()
                .frame(width: shown.width, height: shown.height)
                .rotationEffect(.degrees(edit.angle))
                .offset(offset)
                .allowsHitTesting(false)
            // Mimo rámeček je fotka ztlumená: je vidět, co se ořízne.
            SocialCropShade(frame: frame)
                .fill(.black.opacity(interacting ? 0.45 : 0.72), style: FillStyle(eoFill: true))
                .allowsHitTesting(false)
            RoundedRectangle(cornerRadius: 2)
                .strokeBorder(.white.opacity(0.9), lineWidth: 1)
                .frame(width: frame.width, height: frame.height)
                .overlay { SocialCropGrid().stroke(.white.opacity(0.35), lineWidth: 0.5).opacity(interacting ? 1 : 0) }
                .allowsHitTesting(false)
        }
        .frame(width: space.width, height: space.height)
        .contentShape(Rectangle())
        .clipped()
        .gesture(gestures(frame: frame))
        .animation(.easeOut(duration: 0.15), value: interacting)
        .accessibilityElement()
        .accessibilityLabel("Výřez fotky")
        .accessibilityHint("Táhnutím fotku posuneš, dvěma prsty ji přiblížíš nebo otočíš.")
    }

    private func gestures(frame: CGSize) -> some Gesture {
        let pan = DragGesture(minimumDistance: 0)
            .onChanged { value in
                dragging = true
                drag = value.translation
            }
            .onEnded { value in
                commit { $0.offset.x += value.translation.width / frame.width; $0.offset.y += value.translation.height / frame.width }
                drag = .zero
                dragging = false
                settle()
            }
        let pinch = MagnifyGesture()
            .onChanged { value in
                magnifying = true
                magnify = value.magnification
            }
            .onEnded { value in
                commit { $0.zoom *= value.magnification }
                magnify = 1
                magnifying = false
                settle()
            }
        let turn = RotateGesture()
            .onChanged { value in
                rotating = true
                rotate = value.rotation
            }
            .onEnded { value in
                commit { $0.angle += value.rotation.degrees }
                rotate = .zero
                rotating = false
                settle()
            }
        return SimultaneousGesture(pan, SimultaneousGesture(pinch, turn))
    }

    private func commit(_ change: (inout SocialPhotoEdit) -> Void) {
        change(&photos[index].edit)
    }

    /// Po dotažení gest fotku vrátí tak, aby kryla celý rámeček.
    private func settle() {
        guard !interacting else { return }
        let clamped = SocialPhotoGeometry.clamped(photos[index].edit, image: current.source.size, ratio: ratio)
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.32, dampingFraction: 0.86)) {
            photos[index].edit = clamped
        }
    }

    // MARK: Ovládání

    private var controls: some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                ForEach(SocialPhotoFormat.allCases) { option in
                    Button {
                        changeFormat(option)
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: option.icon)
                                .font(.system(size: 16, weight: .semibold))
                            Text(option.title)
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundStyle(format == option ? .black : .white.opacity(0.8))
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(format == option ? Theme.brand : .white.opacity(0.08),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(format == option ? .isSelected : [])
                    .accessibilityLabel("Formát \(option.title)")
                }
            }
            HStack(spacing: 10) {
                toolButton("Otočit o 90°", icon: "rotate.right") {
                    var edit = photos[index].edit
                    // Na nejbližší pravý úhel a o 90° dál.
                    edit.angle = ((edit.angle / 90).rounded() * 90 + 90).truncatingRemainder(dividingBy: 360)
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        photos[index].edit = SocialPhotoGeometry.clamped(edit, image: current.source.size, ratio: ratio)
                    }
                }
                toolButton("Obnovit", icon: "arrow.counterclockwise") {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        photos[index].edit = SocialPhotoGeometry.clamped(SocialPhotoEdit(), image: current.source.size, ratio: ratio)
                    }
                }
                .disabled(current.edit == SocialPhotoGeometry.clamped(SocialPhotoEdit(), image: current.source.size, ratio: ratio))
            }
            if photos.count > 1 {
                thumbnails
            } else {
                Text("Táhni pro posun, dvěma prsty přibliž nebo otoč.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    private func toolButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(.white.opacity(0.08), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var thumbnails: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(photos) { photo in
                    Button {
                        selection = photo.id
                    } label: {
                        Image(uiImage: photo.source)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 52, height: 52)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(Theme.brand, lineWidth: photo.id == selection ? 2.5 : 0)
                            }
                            .opacity(photo.id == selection ? 1 : 0.6)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Fotka \((photos.firstIndex(of: photo) ?? 0) + 1)")
                    .accessibilityAddTraits(photo.id == selection ? .isSelected : [])
                }
            }
            .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
    }

    private func changeFormat(_ option: SocialPhotoFormat) {
        guard option != format else { return }
        let newRatio = option.ratio(for: photos.first?.source.size ?? .zero)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
            format = option
            for i in photos.indices {
                photos[i].edit = SocialPhotoGeometry.clamped(photos[i].edit, image: photos[i].source.size, ratio: newRatio)
            }
        }
    }

    private func finish() {
        saving = true
        let snapshot = photos
        let ratio = ratio
        let format = format
        Task {
            let rendered = await Task.detached(priority: .userInitiated) {
                var out: [UUID: Data] = [:]
                for photo in snapshot {
                    let edit = SocialPhotoGeometry.clamped(photo.edit, image: photo.source.size, ratio: ratio)
                    out[photo.id] = SocialPhotoGeometry.render(photo.source, edit: edit, ratio: ratio)
                }
                return out
            }.value
            saving = false
            onDone(snapshot, format, rendered)
        }
    }
}

/// Plocha mimo rámeček (vyplňuje se s eoFill).
private struct SocialCropShade: Shape {
    var frame: CGSize

    func path(in rect: CGRect) -> Path {
        var path = Path(rect.insetBy(dx: -2000, dy: -2000))
        path.addRect(CGRect(x: rect.midX - frame.width / 2, y: rect.midY - frame.height / 2,
                            width: frame.width, height: frame.height))
        return path
    }
}

/// Mřížka třetin při posouvání.
private struct SocialCropGrid: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for i in 1...2 {
            let x = rect.minX + rect.width * CGFloat(i) / 3
            let y = rect.minY + rect.height * CGFloat(i) / 3
            path.move(to: CGPoint(x: x, y: rect.minY)); path.addLine(to: CGPoint(x: x, y: rect.maxY))
            path.move(to: CGPoint(x: rect.minX, y: y)); path.addLine(to: CGPoint(x: rect.maxX, y: y))
        }
        return path
    }
}
