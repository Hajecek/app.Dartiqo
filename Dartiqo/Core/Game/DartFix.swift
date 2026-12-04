import Foundation

/// Oprava zapsaného hodu: která pole přicházejí v úvahu místo toho, které je zapsané.
/// Hod se nejčastěji splete o drát, takže předvolby jsou pole nejblíž místu, kam šipka dopadla.
public extension BoardGeometry {
    /// Jak daleko je bod desky od pole, v poloměrech doublu. Nula znamená, že bod v poli leží.
    static func distance(x: Double, y: Double, to dart: Dart) -> Double {
        guard x.isFinite, y.isFinite else { return .infinity }
        let radius = hypot(x, y)
        if dart.segment == 0 { return max(1 - radius, 0) }
        if dart.segment == 25 {
            return dart.multiplier == 2 ? max(radius - innerBull, 0) : max(innerBull - radius, radius - outerBull, 0)
        }
        guard let index = sectors.firstIndex(of: dart.segment) else { return .infinity }
        // O kolik je bod za hranou výseče (0 = leží v ní).
        let axis = -Double.pi / 2 + Double(index) * Double.pi / 10
        var turn = abs(atan2(y, x) - axis).truncatingRemainder(dividingBy: 2 * Double.pi)
        if turn > Double.pi { turn = 2 * Double.pi - turn }
        let over = max(turn - Double.pi / 20, 0)
        // V rámu té hrany: podél ní a kolmo na ni. Pruh pole na ní zabírá `inner…outer`.
        let along = radius * cos(over), across = radius * sin(over)
        func band(_ inner: Double, _ outer: Double) -> Double {
            hypot(along - min(max(along, inner), outer), across)
        }
        switch dart.multiplier {
        case 2: return band(doubleInner, 1)
        case 3: return band(tripleInner, tripleOuter)
        default: return min(band(outerBull, tripleInner), band(tripleOuter, doubleInner))
        }
    }

    /// Pole, na která se hod nejspíš opraví, nejbližší první. Měří se od místa dopadu: to hod nese sám,
    /// a když ne (pole k němu hráč vybral ručně), platí `landed`, třeba hrot označený na fotce. Bez obojího
    /// se měří od středu zapsaného pole. Zapsané pole ani „mimo" mezi nimi nejsou.
    /// Hod mimo bez místa dopadu nemá kam ukázat a nevrátí nic. `segments` omezí pole na čísla,
    /// která se ve hře zapisují (cricket, trénink na vybraná čísla).
    static func likelyFixes(
        for dart: Dart, landed: (x: Double, y: Double)? = nil, limit: Int = 3, segments: [Int]? = nil
    ) -> [Dart] {
        guard limit > 0 else { return [] }
        let spot: (x: Double, y: Double)
        if let x = dart.x, let y = dart.y, x.isFinite, y.isFinite {
            spot = (x, y)
        } else if let landed, landed.x.isFinite, landed.y.isFinite {
            spot = landed
        } else if dart.segment == 25 {
            // Bez místa dopadu se 25 a bull pletou spolu, ne se singlem nad nimi.
            spot = (0, 0)
        } else if let centre = marker(for: dart) {
            spot = centre
        } else {
            return []
        }
        var ranked: [(gap: Double, order: Int, dart: Dart)] = []
        for (order, other) in Dart.targets.enumerated() where other != dart {
            if let segments, !segments.contains(other.segment) { continue }
            ranked.append((distance(x: spot.x, y: spot.y, to: other), order, other))
        }
        // Stejně vzdálená pole drží pořadí z `Dart.targets`, ať je výsledek pokaždé stejný.
        ranked.sort { first, second in
            first.gap == second.gap ? first.order < second.order : first.gap < second.gap
        }
        return ranked.prefix(limit).map { $0.dart }
    }
}
