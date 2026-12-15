import SwiftUI

/// Barvy obrazovky před zápasem: ty žlutě, soupeř bíle, prohra červeně.
enum H2HPalette {
    static let mine = Theme.brand
    static let theirs = Color.white
    static let loss = Color(red: 1, green: 0.36, blue: 0.33)
    /// Ztlumení horší hodnoty v řádku srovnání.
    static let dimmed = 0.42

    static func outcome(_ outcome: H2HOutcome) -> Color {
        switch outcome {
        case .win: return mine
        case .loss: return loss
        case .draw: return Color.white.opacity(0.45)
        }
    }
}

/// Geometrie křivek grafu.
enum H2HCurve {
    /// Body rozložené rovnoměrně po šířce, hodnoty na výšku podle rozsahu (nahoře maximum).
    static func points(_ values: [Double], range: ClosedRange<Double>, in rect: CGRect) -> [CGPoint] {
        guard !values.isEmpty else { return [] }
        let span = max(range.upperBound - range.lowerBound, 0.0001)
        let step = values.count > 1 ? rect.width / CGFloat(values.count - 1) : 0
        return values.enumerated().map { index, value in
            let x = values.count > 1 ? rect.minX + CGFloat(index) * step : rect.midX
            let unit = (value - range.lowerBound) / span
            return CGPoint(x: x, y: rect.maxY - CGFloat(unit) * rect.height)
        }
    }

    /// Hladká křivka Catmull-Rom převedená na kubické Bézierky.
    static func smooth(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        guard points.count > 1 else { return path }
        for index in 0..<(points.count - 1) {
            let p0 = points[max(index - 1, 0)]
            let p1 = points[index]
            let p2 = points[index + 1]
            let p3 = points[min(index + 2, points.count - 1)]
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            path.addCurve(to: p2, control1: c1, control2: c2)
        }
        return path
    }

    /// Schody: vodorovně, pak svisle. Pro vývoj bilance.
    static func steps(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: point.x, y: path.currentPoint?.y ?? point.y))
            path.addLine(to: point)
        }
        return path
    }

    /// Plocha pod křivkou až ke spodní hraně.
    static func area(under line: Path, points: [CGPoint], bottom: CGFloat) -> Path {
        guard let first = points.first, let last = points.last else { return Path() }
        var path = line
        path.addLine(to: CGPoint(x: last.x, y: bottom))
        path.addLine(to: CGPoint(x: first.x, y: bottom))
        path.closeSubpath()
        return path
    }
}

/// Graf na obrazovce před zápasem. Křivky se kreslí zleva doprava, když `revealed` přejde na true.
struct H2HLineChart: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var chart: H2HChart
    var opponentName: String
    var revealed: Bool

    /// Výška kreslicí plochy, obrazovka ji natáhne podle volného místa.
    var plotHeight: CGFloat = 100
    private let outcomeRow: CGFloat = 20
    /// Místo vpravo pro koncové štítky, ať se nepřekrývají s posledním bodem.
    private let trailingInset: CGFloat = 6
    private let topInset: CGFloat = 16

    var body: some View {
        GeometryReader { geo in
            let rect = CGRect(x: 8, y: topInset, width: geo.size.width - 8 - trailingInset, height: plotHeight - topInset - 6)
            let range = valueRange
            let mine = H2HCurve.points(chart.mine, range: range, in: rect)
            let theirs = H2HCurve.points(chart.theirs, range: range, in: rect)
            let myLine = line(mine)
            let theirLine = line(theirs)

            ZStack(alignment: .topLeading) {
                grid(rect)

                if let reference = chart.reference {
                    referenceLine(reference, range: range, rect: rect)
                }

                H2HCurve.area(under: myLine, points: mine, bottom: rect.maxY + 6)
                    .fill(LinearGradient(
                        colors: [H2HPalette.mine.opacity(0.35), H2HPalette.mine.opacity(0)],
                        startPoint: .top,
                        endPoint: .bottom
                    ))
                    .opacity(revealed ? 1 : 0)
                    .animation(late(0.9), value: revealed)

                if !theirs.isEmpty {
                    theirLine
                        .trim(from: 0, to: revealed ? 1 : 0)
                        .stroke(H2HPalette.theirs.opacity(0.75), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        .animation(draw(delay: 0.1), value: revealed)
                }
                myLine
                    .trim(from: 0, to: revealed ? 1 : 0)
                    .stroke(H2HPalette.mine, style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))
                    .animation(draw(delay: 0), value: revealed)

                endMarkers(mine: mine, theirs: theirs, width: geo.size.width)
                    .opacity(revealed ? 1 : 0)
                    .animation(late(1.3), value: revealed)

                if !chart.outcomes.isEmpty {
                    outcomes(mine: mine)
                        .opacity(revealed ? 1 : 0)
                        .animation(late(1.0), value: revealed)
                }
            }
        }
        .frame(height: plotHeight + (chart.outcomes.isEmpty ? 0 : outcomeRow))
        .accessibilityHidden(true)
    }

    // MARK: Části

    private func line(_ points: [CGPoint]) -> Path {
        chart.kind == .record ? H2HCurve.steps(points) : H2HCurve.smooth(points)
    }

    private var valueRange: ClosedRange<Double> {
        let values = chart.mine + chart.theirs + [chart.reference].compactMap { $0 }
        guard let low = values.min(), let high = values.max() else { return 0...1 }
        if chart.kind == .record { return 0...max(high, 1) }
        let span = max(high - low, 2)
        let pad = span * 0.08
        return (low - pad)...(high + pad)
    }

    private func grid(_ rect: CGRect) -> some View {
        Path { path in
            for fraction in [0.0, 0.5, 1.0] {
                let y = rect.minY + rect.height * fraction
                path.move(to: CGPoint(x: rect.minX, y: y))
                path.addLine(to: CGPoint(x: rect.maxX, y: y))
            }
        }
        .stroke(Color.white.opacity(0.06), lineWidth: 1)
    }

    private func referenceLine(_ value: Double, range: ClosedRange<Double>, rect: CGRect) -> some View {
        let y = H2HCurve.points([value], range: range, in: rect)[0].y
        return ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: y))
                path.addLine(to: CGPoint(x: rect.maxX, y: y))
            }
            .stroke(H2HPalette.theirs.opacity(0.8), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
            Text("\(opponentName.uppercased()) \(Self.format(value, kind: chart.kind))")
                .font(.system(size: 8, weight: .heavy))
                .kerning(0.6)
                .foregroundStyle(H2HPalette.theirs.opacity(0.8))
                .lineLimit(1)
                .offset(x: rect.minX, y: y - 13)
        }
        .opacity(revealed ? 1 : 0)
        .animation(late(0.3), value: revealed)
    }

    @ViewBuilder
    private func endMarkers(mine: [CGPoint], theirs: [CGPoint], width: CGFloat) -> some View {
        let myLast = chart.mine.last
        let theirLast = chart.theirs.last
        // Výš ležící hodnota dostane štítek nad bodem, druhá pod ním.
        let mineOnTop = (myLast ?? 0) >= (theirLast ?? -.infinity)
        ZStack(alignment: .topLeading) {
            if let point = theirs.last, let value = theirLast {
                dot(point, color: H2HPalette.theirs, size: 7)
                pill(value, color: H2HPalette.theirs, at: point, above: !mineOnTop, width: width)
            }
            if let point = mine.last, let value = myLast {
                dot(point, color: H2HPalette.mine, size: 8)
                pill(value, color: H2HPalette.mine, at: point, above: mineOnTop, width: width)
            }
        }
    }

    private func dot(_ point: CGPoint, color: Color, size: CGFloat) -> some View {
        Circle()
            .fill(color)
            .overlay(Circle().strokeBorder(Color.black, lineWidth: 2))
            .frame(width: size + 2, height: size + 2)
            .position(point)
    }

    private func pill(_ value: Double, color: Color, at point: CGPoint, above: Bool, width: CGFloat) -> some View {
        Text(Self.format(value, kind: chart.kind))
            .font(.system(size: 9, weight: .heavy))
            .monospacedDigit()
            .foregroundStyle(.black)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color, in: Capsule())
            .fixedSize()
            .position(
                x: min(point.x - 20, width - 22),
                y: above ? max(point.y - 12, 7) : min(point.y + 12, plotHeight - 4)
            )
    }

    private func outcomes(mine: [CGPoint]) -> some View {
        ForEach(Array(zip(chart.outcomes.indices, chart.outcomes)), id: \.0) { index, outcome in
            if mine.indices.contains(index) {
                Text(outcome.short)
                    .font(.system(size: 7, weight: .heavy))
                    .foregroundStyle(.black)
                    .frame(width: 13, height: 13)
                    .background(H2HPalette.outcome(outcome), in: Circle())
                    .position(x: mine[index].x, y: plotHeight + outcomeRow / 2)
            }
        }
    }

    // MARK: Animace

    private func draw(delay: Double) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: 1.4).delay(delay)
    }

    private func late(_ delay: Double) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: 0.4).delay(delay)
    }

    static func format(_ value: Double, kind: H2HChart.Kind) -> String {
        kind == .record
            ? "\(Int(value.rounded()))"
            : value.formatted(.number.precision(.fractionLength(1)))
    }
}

#Preview("Průměry") {
    H2HLineChart(
        chart: H2HChart(
            kind: .averages,
            mine: [48, 52, 50, 58, 56, 62, 60, 63],
            theirs: [52, 50, 54, 49, 52, 50, 53, 51],
            outcomes: [.win, .loss, .loss, .win, .win, .win, .loss, .win],
            reference: nil
        ),
        opponentName: "Tomáš",
        revealed: true
    )
    .padding()
    .background(.black)
}

#Preview("Bilance") {
    H2HLineChart(
        chart: H2HChart(kind: .record, mine: [1, 1, 2, 3], theirs: [0, 1, 1, 1], outcomes: [.win, .loss, .win, .win], reference: nil),
        opponentName: "Tomáš",
        revealed: true
    )
    .padding()
    .background(.black)
}

#Preview("Forma proti botovi") {
    H2HLineChart(
        chart: H2HChart(kind: .form, mine: [44, 49, 43, 52, 50, 55, 53, 57, 55, 58], theirs: [], outcomes: [], reference: 60),
        opponentName: "Viktor",
        revealed: true
    )
    .padding()
    .background(.black)
}
