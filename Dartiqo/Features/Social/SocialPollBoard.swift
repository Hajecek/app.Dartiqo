import SwiftUI

/// Barvy a čísla šipkového terče pro ankety.
enum DartBoard {
    static let red = Color(red: 0.90, green: 0.20, blue: 0.22)
    static let green = Color(red: 0.13, green: 0.68, blue: 0.38)
    static let cream = Color(red: 0.96, green: 0.90, blue: 0.76)
    static let blue = Color(red: 0.30, green: 0.60, blue: 1.0)
    static let orange = Color(red: 1.0, green: 0.56, blue: 0.16)
    static let board = Color(white: 0.07)

    /// Barva odpovědi: červená a zelená jako double pole, pak žlutá, krémová, modrá a oranžová.
    static let options: [Color] = [red, green, Theme.brand, cream, blue, orange]
    static func color(_ index: Int) -> Color { options[index % options.count] }

    /// Čísla po obvodu terče, od dvacítky nahoře po směru hodin.
    static let numbers = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
}

/// Výseč mezikruží. Úhly jsou zlomky kruhu od dvanácti hodin po směru hodin.
struct BoardWedge: Shape {
    var start: Double
    var end: Double
    var inner: CGFloat
    var outer: CGFloat

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(start, end) }
        set { start = newValue.first; end = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let from = Angle.degrees(start * 360 - 90)
        let to = Angle.degrees(end * 360 - 90)
        var path = Path()
        guard end > start else { return path }
        path.addArc(center: center, radius: radius * outer, startAngle: from, endAngle: to, clockwise: false)
        path.addArc(center: center, radius: radius * inner, startAngle: to, endAngle: from, clockwise: true)
        path.closeSubpath()
        return path
    }
}

/// Šipkový terč. Bez výsledků je to klasický terč, s výsledky se pás doublů
/// rozdělí na barevné výseče podle podílu hlasů a moje odpovědi dostanou zásah.
struct SocialPollBoard: View {
    /// Podíl hlasů pro každou odpověď (součet 1). nil = klasický terč.
    var shares: [Double]?
    /// Indexy odpovědí, kam jsem hlasoval.
    var hits: Set<Int> = []
    /// Čísla po obvodu (u malého terče je vynech).
    var numbers = true
    /// 0…1, výseče se při změně rozjedou po obvodu.
    var progress: Double = 1

    /// Poloměr hrací plochy vůči celému terči.
    private var face: CGFloat { numbers ? 0.84 : 1 }

    private var segments: [(start: Double, end: Double)] {
        guard let shares else { return [] }
        var start = 0.0
        return shares.map { share in
            let range = (start: start * progress, end: (start + share) * progress)
            start += share
            return range
        }
    }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let radius = size / 2 * face
            ZStack {
                Circle().fill(Color.black)
                Circle().strokeBorder(.white.opacity(0.10), lineWidth: 1)
                if numbers { numberRing(size: size) }
                ZStack {
                    singles
                    trebles
                    doubles
                    bull
                    hitMarks(radius: radius)
                }
                .frame(width: radius * 2, height: radius * 2)
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// Dvacet polí střídavě tmavých a krémových (ztlumené, ať terč nekřičí).
    private var singles: some View {
        ForEach(0..<20, id: \.self) { index in
            BoardWedge(start: (Double(index) - 0.5) / 20, end: (Double(index) + 0.5) / 20, inner: 0.30, outer: 0.80)
                .fill(index.isMultiple(of: 2) ? DartBoard.board : DartBoard.cream.opacity(0.22))
        }
    }

    private var trebles: some View {
        ForEach(0..<20, id: \.self) { index in
            BoardWedge(start: (Double(index) - 0.5) / 20, end: (Double(index) + 0.5) / 20, inner: 0.50, outer: 0.57)
                .fill((index.isMultiple(of: 2) ? DartBoard.red : DartBoard.green).opacity(0.55))
        }
    }

    /// Pás doublů: bez výsledků klasika, s výsledky barevné výseče odpovědí.
    @ViewBuilder private var doubles: some View {
        if shares == nil {
            ForEach(0..<20, id: \.self) { index in
                BoardWedge(start: (Double(index) - 0.5) / 20, end: (Double(index) + 0.5) / 20, inner: 0.80, outer: 1)
                    .fill((index.isMultiple(of: 2) ? DartBoard.red : DartBoard.green).opacity(0.75))
            }
        } else {
            BoardWedge(start: 0, end: 1, inner: 0.80, outer: 1)
                .fill(.white.opacity(0.06))
            ForEach(Array(segments.enumerated()), id: \.offset) { index, range in
                BoardWedge(start: range.start, end: range.end, inner: 0.80, outer: 1)
                    .fill(DartBoard.color(index).opacity(hits.isEmpty || hits.contains(index) ? 1 : 0.8))
                    .overlay {
                        BoardWedge(start: range.start, end: range.end, inner: 0.80, outer: 1)
                            .stroke(Color.black, lineWidth: 1.5)
                    }
            }
        }
        // Drátky mezi poli.
        ForEach(0..<20, id: \.self) { index in
            BoardWedge(start: (Double(index) - 0.5) / 20, end: (Double(index) - 0.5) / 20 + 0.0001, inner: 0.30, outer: shares == nil ? 1 : 0.80)
                .stroke(.white.opacity(0.10), lineWidth: 0.5)
        }
    }

    private var bull: some View {
        ZStack {
            Circle()
                .fill(DartBoard.green)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .scaleEffect(0.30)
            Circle()
                .fill(DartBoard.red)
                .scaleEffect(0.15)
        }
    }

    /// Bílé zásahy uprostřed mých výsečí.
    private func hitMarks(radius: CGFloat) -> some View {
        ForEach(Array(segments.enumerated()), id: \.offset) { index, range in
            if hits.contains(index), range.end > range.start {
                let angle = ((range.start + range.end) / 2) * 2 * .pi
                Circle()
                    .fill(.white)
                    .frame(width: max(5, radius * 0.13), height: max(5, radius * 0.13))
                    .overlay(Circle().strokeBorder(.black, lineWidth: 1.5))
                    .shadow(color: .black.opacity(0.6), radius: 2)
                    .offset(x: sin(angle) * radius * 0.9, y: -cos(angle) * radius * 0.9)
                    .transition(.scale.combined(with: .opacity))
            }
        }
    }

    private func numberRing(size: CGFloat) -> some View {
        ForEach(0..<20, id: \.self) { index in
            let angle = Double(index) / 20 * 2 * .pi
            Text("\(DartBoard.numbers[index])")
                .font(.system(size: size * 0.062, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
                .offset(x: sin(angle) * size * 0.46, y: -cos(angle) * size * 0.46)
        }
    }
}

/// Malý terčík u odpovědi v barvě její výseče. Vybraný dostane zásah.
/// U ankety s více odpověďmi je hranatý.
struct SocialPollTarget: View {
    var index: Int
    var hit: Bool = false
    var lit: Bool = true
    var square: Bool = false
    var size: CGFloat = 28

    var body: some View {
        let color = DartBoard.color(index)
        ZStack {
            outer
                .fill(hit ? color : color.opacity(lit ? 0.16 : 0.06))
            outer
                .strokeBorder(color.opacity(lit ? 1 : 0.4), lineWidth: 2)
            Circle()
                .strokeBorder(hit ? Color.black.opacity(0.55) : color.opacity(lit ? 0.8 : 0.35), lineWidth: 1.5)
                .frame(width: size * 0.5, height: size * 0.5)
            Circle()
                .fill(hit ? .white : color.opacity(lit ? 1 : 0.4))
                .frame(width: size * (hit ? 0.26 : 0.16), height: size * (hit ? 0.26 : 0.16))
                .overlay {
                    if hit { Circle().strokeBorder(.black, lineWidth: 1) }
                }
        }
        .frame(width: size, height: size)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: hit)
        .animation(.snappy, value: lit)
        .accessibilityHidden(true)
    }

    private var outer: some InsettableShape {
        RoundedRectangle(cornerRadius: square ? size * 0.28 : size / 2, style: .continuous)
    }
}

#Preview {
    VStack(spacing: 20) {
        SocialPollBoard()
            .frame(width: 140)
        SocialPollBoard(shares: [0.54, 0.31, 0.15], hits: [0])
            .frame(width: 140)
        HStack {
            ForEach(0..<6) { SocialPollTarget(index: $0, hit: $0 == 1) }
        }
    }
    .padding()
    .background(.black)
}
