import SwiftUI
import UIKit

/// Společná plocha zápisu pro zápas i trénink. Barvy sedí na zápasové plátno.
enum ScoringChrome {
    static let coral = Color(red: 1, green: 0.32, blue: 0.20)
    static let amber = Color(red: 1, green: 0.60, blue: 0.10)
    static let ink = Color(red: 0.045, green: 0.10, blue: 0.075)
    static let green = Color(red: 0.13, green: 0.80, blue: 0.49)
    static let aiTipSoft = Color(red: 0.78, green: 0.95, blue: 0.90)
    /// Tmavší zelená pod bílým textem AI tipů v políčkách.
    static let aiTip = Color(red: 0.02, green: 0.42, blue: 0.36)
    /// Sehrávka — amber, ať se neplete s checkoutem.
    static let setupTip = Color(red: 0.42, green: 0.24, blue: 0.02)
    /// Pauza po kole, než se ukáže další — stejná v zápase i tréninku.
    static func visitHoldSeconds(botDelay: Double = 1.5, reduceMotion: Bool) -> Double {
        reduceMotion ? 0.45 : max(1.8, min(2.8, botDelay + 0.6))
    }

    /// U čísel není co prohlížet na terči. Krátká pauza jen proto, aby byly vidět všechny tři šipky, než přijde další hráč.
    static func gridVisitHoldSeconds(reduceMotion: Bool) -> Double {
        reduceMotion ? 0.15 : 0.4
    }

    /// Nápověda zavření / sehrávky do tří slotů (zápas i trénink).
    struct CheckoutGuide: Equatable {
        var route: [Dart] = []
        var note: String? = nil
        var setupLeave: String? = nil
    }

    static func checkoutGuide(
        remaining: Int,
        rule: OutRule = .double,
        thrown: Int,
        opened: Bool = true,
        enabled: Bool = true
    ) -> CheckoutGuide {
        // Sehrávka se počítá dopředu. Klepnutí na číslo pak nečeká na hledání cesty.
        Checkout.prepare()
        guard enabled else { return CheckoutGuide() }
        let dartsLeft = max(0, 3 - thrown)
        if !opened { return CheckoutGuide(note: "double in") }
        guard dartsLeft > 0 else { return CheckoutGuide() }
        if let route = Checkout.route(for: remaining, rule: rule, darts: dartsLeft) {
            return CheckoutGuide(route: route)
        }
        if remaining <= 170, let setup = Checkout.setup(for: remaining, rule: rule, darts: dartsLeft) {
            return CheckoutGuide(route: setup.darts, setupLeave: setup.leaveLabel)
        }
        return CheckoutGuide()
    }
}

/// Slot aktuálního hodu: šipka, AI checkout, sehrávka, nebo prázdné s poznámkou.
struct ThrowSlotTile: View {
    var index: Int
    var dart: Dart?
    var suggestion: Dart? = nil
    var note: String? = nil
    var setupLeave: String? = nil
    /// Stejné glass pozadí jako lišta setů / legů — světlý text a jemnější sloty.
    var onGlass: Bool = false
    /// Jen čísla bez dlaždice — třeba v bílém modalu průběhu.
    var plain: Bool = false
    /// Kamera si hrotem téhle šipky není jistá. Slot na to upozorní, ať ji hráč zkontroluje.
    var unsure: Bool = false
    /// Další hod jde doplnit ručně: klepnutí na volný slot nabídne, jak.
    var manual: ManualThrow? = nil
    /// Klepnutí na už zapsanou šipku otevře opravu.
    var onEdit: (() -> Void)? = nil

    private var slotRadius: CGFloat { onGlass ? 12 : 14 }

    @Environment(\.throwTextScale) private var scale

    var body: some View {
        if let dart {
            let face = ThrowSlotFace(index: index, dart: dart, onGlass: onGlass, plain: plain, unsure: unsure)
            if let onEdit {
                Button(action: onEdit) { face }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityHint("Upravit šipku")
            } else {
                face
            }
        } else if let suggestion {
            if let manual {
                // Nápověda zavření zůstává, malé plus v rohu říká, že hod jde doplnit i ručně.
                manualMenu(manual) {
                    suggestionFace(suggestion).overlay(alignment: .topTrailing) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white.opacity(0.75))
                            .padding(4)
                            .accessibilityHidden(true)
                    }
                }
            } else {
                suggestionFace(suggestion)
            }
        } else if let manual {
            manualMenu(manual) {
                ThrowSlotFace(index: index, dart: nil, note: note, onGlass: onGlass, plain: plain, adds: true)
            }
        } else {
            ThrowSlotFace(index: index, dart: nil, note: note, onGlass: onGlass, plain: plain)
        }
    }

    /// Volný slot jako nabídka: šipka mimo terč, nebo šipka v terči, kterou kamera nezapsala.
    /// S `onOpen` místo nabídky otevře okno, kde se pole vybere celé.
    @ViewBuilder
    private func manualMenu<Face: View>(_ manual: ManualThrow, @ViewBuilder face: () -> Face) -> some View {
        if let onOpen = manual.onOpen {
            Button(action: onOpen) { face().contentShape(Rectangle()) }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityHint("Doplnit hod ručně")
        } else {
            menu(manual, face: face)
        }
    }

    private func menu<Face: View>(_ manual: ManualThrow, @ViewBuilder face: () -> Face) -> some View {
        Menu {
            Button(action: manual.onMiss) { Label("Mimo terč", systemImage: "xmark.circle") }
            if let onMark = manual.onMark {
                Button(action: onMark) { Label("Označit na fotce", systemImage: "scope") }
            }
        } label: {
            face().contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHint("Doplnit hod ručně")
    }

    private func suggestionFace(_ suggestion: Dart) -> some View {
        let setup = setupLeave != nil
        let accent = setup ? ScoringChrome.amber : ScoringChrome.green
        let labelColor: Color = plain ? accent : .white
        let metaColor: Color = plain ? accent.opacity(0.75) : .white.opacity(0.75)
        let tagColor: Color = plain ? accent.opacity(0.7) : .white.opacity(0.85)
        return VStack(spacing: plain ? 2 : (onGlass ? 3 : 5)) {
            HStack(spacing: 3) {
                Image(systemName: setup ? "arrow.turn.up.right" : "sparkles")
                    .font(.system(size: (onGlass || plain ? 8 : 9) * scale, weight: .bold))
                Text(setup ? "Sehrávka" : "AI")
                    .font(AppFont.caption((onGlass || plain ? 9 : 10) * scale, weight: .heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(tagColor)
            Text(suggestion.label)
                .font(AppFont.display((plain ? 26 : (onGlass ? 24 : 28)) * scale, weight: .heavy))
                .foregroundStyle(labelColor)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(setup ? "na \(setupLeave ?? "")" : "\(suggestion.score)")
                .font(AppFont.caption((onGlass || plain ? 11 : 12) * scale, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(metaColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            if !plain {
                RoundedRectangle(cornerRadius: slotRadius, style: .continuous)
                    .fill(setup ? ScoringChrome.setupTip : ScoringChrome.aiTip)
            }
        }
        .overlay {
            if !plain {
                RoundedRectangle(cornerRadius: slotRadius, style: .continuous)
                    .strokeBorder(setup ? ScoringChrome.amber : ScoringChrome.green.opacity(0.55), lineWidth: onGlass ? 1 : 1.5)
            }
        }
        .accessibilityLabel(setup
            ? "\(index + 1). šipka, sehrávka na \(setupLeave ?? ""), hoď \(suggestion.label)"
            : "\(index + 1). šipka, AI nápověda \(suggestion.label)")
    }
}

/// Ruční doplnění hodu, který kamera nezapsala. Nabízí ho volný slot aktuálního hodu.
struct ManualThrow {
    /// Šipka skončila mimo terč.
    var onMiss: () -> Void
    /// Šipka v terči je, hráč označí její hrot na fotce. Nil = fotka není k dispozici.
    var onMark: (() -> Void)?
    /// Otevře okno doplnění hodu (S, D, T a čísla). Nil = jen krátká nabídka výš.
    var onOpen: (() -> Void)? = nil
}

/// Způsob zápisu šipek — sdílený zápasem i tréninkem.
enum ScoringSurface: String, CaseIterable, Identifiable {
    case grid, board, total, voice, camera
    var id: String { rawValue }
    var title: String {
        switch self {
        case .grid: return "Čísla"
        case .board: return "Terč"
        case .total: return "Součet"
        case .voice: return "Hlas"
        case .camera: return "Kamera"
        }
    }
    var icon: String {
        switch self {
        case .grid: return "square.grid.3x3.fill"
        case .board: return "target"
        case .total: return "number"
        case .voice: return "mic.fill"
        case .camera: return "camera.fill"
        }
    }
}

/// Klávesnice součtu kola. Stejná v zápase i tréninku.
struct TotalScorePad: View {
    @Binding var sumText: String
    var showBust: Bool = true
    var onQuick: (Int) -> Void
    var onBust: () -> Void = {}
    var onTap: () -> Void = {}
    @Environment(\.scorePadRow) private var row
    /// Čísla jdou za sebou. Po záseku se neslijí do jednoho překreslení.
    @State private var pace = ScoringPace()

    var body: some View {
        VStack(spacing: 8) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                ForEach([26, 41, 60, 100, 140, 180], id: \.self) { score in
                    InstantPressButton(accessibilityLabel: "Součet \(score)") {
                        onTap()
                        let quick = onQuick
                        pace.enqueue { quick(score) }
                    } label: {
                        Text("\(score)")
                            .font(AppFont.caption(row == nil ? 13 : 20, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: row ?? 44)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                ForEach(keys, id: \.self) { key in
                    if key.isEmpty {
                        Color.clear.frame(maxWidth: .infinity, minHeight: row ?? 48)
                    } else {
                        InstantPressButton(
                            accessibilityLabel: key == "⌫" ? "Smazat" : key == "BUST" ? "Přehoz" : key
                        ) {
                            onTap()
                            pace.enqueue { apply(key) }
                        } label: {
                            Text(key)
                                .font(key == "BUST" || key == "⌫" ? AppFont.caption(row == nil ? 14 : 20, weight: .bold) : AppFont.display(row.map { min(44, $0 * 0.42) } ?? 24, weight: .bold))
                                .foregroundStyle(key == "BUST" ? ScoringChrome.coral : Color.white)
                                .frame(maxWidth: .infinity, minHeight: row ?? 48)
                                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
            }
        }
        .transaction { transaction in
            transaction.animation = nil
            transaction.disablesAnimations = true
        }
    }

    /// Čte součet až ve chvíli zápisu, ať rychlá druhá číslice naváže na první.
    private func apply(_ key: String) {
        if key == "⌫" {
            guard !sumText.isEmpty else { return }
            sumText.removeLast()
        } else if key == "BUST" {
            onBust()
        } else if sumText.count < 3 {
            sumText = sumText == "0" ? key : sumText + key
        }
    }

    private var keys: [String] {
        showBust
            ? ["1", "2", "3", "4", "5", "6", "7", "8", "9", "⌫", "0", "BUST"]
            : ["1", "2", "3", "4", "5", "6", "7", "8", "9", "⌫", "0", ""]
    }
}

/// Karty „kolo hotovo“ při souhrnu součtu / hlasu.
struct VisitHoldSummaryCard: View {
    var title: String
    var value: String
    var labels: [String]
    var onLabel: ((Int) -> Void)? = nil

    var body: some View {
        VStack(spacing: 10) {
            Text(title)
                .font(AppFont.caption(13, weight: .semibold))
                .foregroundStyle(ScoringChrome.ink.opacity(0.55))
            Text(value)
                .font(AppFont.display(48, weight: .bold))
                .foregroundStyle(ScoringChrome.ink)
                .monospacedDigit()
                .contentTransition(.numericText())
            if !labels.isEmpty {
                if let onLabel {
                    HStack(spacing: 8) {
                        ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                            Button { onLabel(index) } label: {
                                Text(label)
                                    .font(AppFont.caption(13, weight: .bold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(ScoringChrome.ink.opacity(0.06), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(index + 1). šipka \(label)")
                            .accessibilityHint("Upravit šipku")
                        }
                    }
                    .foregroundStyle(ScoringChrome.ink.opacity(0.75))
                } else {
                    Text(labels.joined(separator: " · "))
                        .font(AppFont.body(15, weight: .semibold))
                        .foregroundStyle(ScoringChrome.ink.opacity(0.7))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 16)
        .background(.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// Inferované šipky pro zápis součtu (stejná logika jako v zápase).
enum ScoringTotal {
    static func darts(for score: Int) -> [Dart]? {
        guard let route = Match.scoringRoute(score) else { return nil }
        if score == 0 { return [.miss, .miss, .miss] }
        return Array(repeating: .miss, count: max(0, 3 - route.count)) + route
    }
}

/// Po sobě jdoucí čísla se vykreslí zvlášť. Bez toho SwiftUI po záseku ukáže dvě najednou.
/// Třída, ne stav pohledu — výměna úlohy nesmí složit mřížku znovu uprostřed doteku.
@MainActor
final class ScoringPace {
    private var task: Task<Void, Never>?

    func enqueue(_ work: @escaping @MainActor () -> Void) {
        let previous = task
        task = Task { @MainActor in
            _ = await previous?.value
            work()
            // Jeden snímek na číslo. Další klepnutí, které čekalo ve frontě, neskočí do stejného překreslení.
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }
}

/// Číslo se zapíše při doteku, ne až při puštění prstu.
/// SwiftUI `Button` gesto zahodí, když se mřížka mezitím překreslí — rychlé tři šipky se pak ztratí nebo dorazí pozdě.
struct InstantPressButton<Label: View>: View {
    var disabled = false
    var accessibilityLabel: String
    var accessibilityHint: String = ""
    var action: () -> Void
    @ViewBuilder var label: () -> Label
    @State private var pressed = false

    var body: some View {
        label()
            .opacity(!disabled && pressed ? 0.55 : 1)
            .overlay {
                TouchDownCatcher(enabled: !disabled, onDown: {
                    guard !disabled else { return }
                    pressed = true
                    action()
                }, onUp: {
                    pressed = false
                })
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityHint(accessibilityHint)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                guard !disabled else { return }
                action()
            }
    }
}

private struct TouchDownCatcher: UIViewRepresentable {
    var enabled: Bool
    var onDown: () -> Void
    var onUp: () -> Void

    func makeUIView(context: Context) -> TouchDownControl {
        let view = TouchDownControl()
        view.onDown = onDown
        view.onUp = onUp
        view.isEnabled = enabled
        return view
    }

    func updateUIView(_ view: TouchDownControl, context: Context) {
        view.onDown = onDown
        view.onUp = onUp
        view.isEnabled = enabled
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: TouchDownControl, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? 44, height: proposal.height ?? 44)
    }
}

private final class TouchDownControl: UIControl {
    var onDown: (() -> Void)?
    var onUp: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isAccessibilityElement = false
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        releaseScrollDelayIfPinned()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        releaseScrollDelayIfPinned()
    }

    /// Jeden prst = jedno číslo, i když SwiftUI při překreslení tlačítko složí znovu a dotek přijde podruhé.
    private static var claimedTouches: [ObjectIdentifier: CFTimeInterval] = [:]
    private var ownedTouches = Set<ObjectIdentifier>()

    /// ScrollView jinak podrží dotek, než rozhodne, že to není posun. Číslo má jít hned, i když se stránka ještě dá posouvat.
    private func releaseScrollDelayIfPinned() {
        var ancestor = superview
        while let view = ancestor {
            if let scroll = view as? UIScrollView {
                scroll.delaysContentTouches = false
                if !scroll.isScrollEnabled {
                    scroll.canCancelContentTouches = false
                }
            }
            ancestor = view.superview
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        guard isEnabled else { return }
        let fresh = touches.filter { touch in
            let id = ObjectIdentifier(touch)
            guard Self.claimedTouches[id] == nil else { return false }
            Self.claimedTouches[id] = CACurrentMediaTime()
            ownedTouches.insert(id)
            return true
        }
        guard !fresh.isEmpty else { return }
        onDown?()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)
        release(touches, keepClaim: false)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesCancelled(touches, with: event)
        release(touches, keepClaim: true)
    }

    private func release(_ touches: Set<UITouch>, keepClaim: Bool) {
        let mine = touches.contains { ownedTouches.contains(ObjectIdentifier($0)) }
        for touch in touches {
            let id = ObjectIdentifier(touch)
            ownedTouches.remove(id)
            if keepClaim {
                // Zrušený dotek při překreslení ještě chvíli patří tomuto gestu, ať se číslo nezapíše podruhé.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    Self.claimedTouches.removeValue(forKey: id)
                }
            } else {
                Self.claimedTouches.removeValue(forKey: id)
            }
        }
        if mine { onUp?() }
    }
}

/// Ruční zápis šipky. Bez `numbers` je celá mřížka 1–20, jinak jen zvolená pole.
struct ManualScorePad: View {
    @Binding var multiplier: Int
    /// Jedno zvýrazněné pole, třeba aktuální cíl Kolem hodin. `nil` je obyčejná mřížka.
    var focus: Int? = nil
    /// Jen tahle pole, v daném pořadí. `nil` nechá klávesnici 1–20.
    var numbers: [Int]? = nil
    var onSelect: () -> Void = {}
    var onHit: (Dart) -> Void
    /// Výška řady ve velkém okně. `nil` = telefon.
    @Environment(\.scorePadRow) private var row
    /// Šipky jdou za sebou, ať se po záseku neobjeví dvě pole najednou.
    @State private var pace = ScoringPace()

    private var accent: Color {
        switch multiplier {
        case 2: return ScoringChrome.coral
        case 3: return ScoringChrome.green
        default: return .white
        }
    }
    private var bullDisabled: Bool { multiplier == 3 }
    private var limited: Bool { numbers != nil }
    private var shownNumbers: [Int] {
        if let numbers, !numbers.isEmpty { return numbers }
        return Array(1...20)
    }
    /// Málo polí = větší tlačítka. Celá klávesnice zůstane hustá.
    private var roomy: Bool { limited && shownNumbers.count <= 8 }
    private var tileHeight: CGFloat {
        if let row { return roomy ? max(64, row * 1.4) : row }
        return roomy ? 64 : 44
    }
    private var tileFont: CGFloat {
        if let row { return max(roomy ? 32 : 24, min(48, tileHeight * 0.42)) }
        return roomy ? 32 : 24
    }
    private var limitedColumns: Int {
        let count = shownNumbers.count + 1
        if count <= 4 { return count }
        if count <= 8 { return 4 }
        return 5
    }

    var body: some View {
        VStack(spacing: 8) {
            if limited {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: limitedColumns), spacing: 6) {
                    ForEach(shownNumbers, id: \.self) { number in
                        segmentKey(number)
                    }
                    missKey
                }
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                    ForEach(1...20, id: \.self) { number in
                        segmentKey(number)
                    }
                }
                HStack(spacing: 6) {
                    segmentKey(25)
                    missKey
                }
            }

            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    multiplierButton("Double", value: 2, tint: ScoringChrome.coral)
                    multiplierButton("Triple", value: 3, tint: ScoringChrome.green)
                }
            }
        }
        .transaction { transaction in
            transaction.animation = nil
            transaction.disablesAnimations = true
        }
    }

    private var multiplierName: String {
        multiplier == 3 ? "Triple" : multiplier == 2 ? "Double" : "Single"
    }

    private func segmentKey(_ number: Int) -> some View {
        let bull = number == 25
        let disabled = bull && bullDisabled
        let title = bull ? (multiplier == 2 ? "50" : "25") : "\(number)"
        return InstantPressButton(
            disabled: disabled,
            accessibilityLabel: bull ? (multiplier == 2 ? "Bull 50" : "Outer 25") : "\(multiplierName) \(number)",
            accessibilityHint: disabled ? "Triple bull neexistuje" : ""
        ) {
            if bull {
                score(Dart(25, min(max(multiplier, 1), 2)))
            } else {
                score(Dart(number, multiplier))
            }
        } label: {
            Text(title)
                .font(AppFont.display(tileFont, weight: .bold))
                .foregroundStyle(disabled ? Color.white.opacity(0.22) : accent)
                .frame(maxWidth: .infinity, minHeight: tileHeight)
                .background(tileFill(focused: focus == number && !disabled, dimmed: disabled), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(tileStroke(focused: focus == number && !disabled))
        }
        .accessibilityAddTraits(focus == number && !disabled ? .isSelected : [])
    }

    private var missKey: some View {
        let locked = !limited && bullDisabled
        return InstantPressButton(
            disabled: locked,
            accessibilityLabel: "Mimo terč, 0 bodů"
        ) {
            score(.miss)
        } label: {
            Text("0")
                .font(AppFont.display(tileFont, weight: .bold))
                .foregroundStyle(locked ? Color.white.opacity(0.22) : .white)
                .frame(maxWidth: .infinity, minHeight: tileHeight)
                .background(Color.white.opacity(locked ? 0.03 : 0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    /// Po zápisu šipky vypne Double / Triple — další hod začíná jako single.
    /// Samotný zápis jde až po předchozí šipce, mimo gesto, ať se číselník při překreslení nezasekne.
    private func score(_ dart: Dart) {
        multiplier = 1
        let deliver = onHit
        pace.enqueue { deliver(dart) }
    }

    private func tileFill(focused: Bool, dimmed: Bool = false) -> Color {
        if dimmed { return Color.white.opacity(0.03) }
        if focused { return ScoringChrome.coral.opacity(0.28) }
        return Color.white.opacity(0.08)
    }

    private func tileStroke(focused: Bool) -> some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(focused ? ScoringChrome.coral : .clear, lineWidth: 1.5)
    }

    private func multiplierButton(_ title: String, value: Int, tint: Color) -> some View {
        let selected = multiplier == value
        return Button {
            onSelect()
            multiplier = selected ? 1 : value
        } label: {
            Text(title)
                .font((row == nil ? Font.subheadline : .title3).weight(.bold))
                .foregroundStyle(selected ? Theme.onAccent : .white)
                .frame(maxWidth: .infinity, minHeight: row.map { max(44, min(72, $0 * 0.8)) } ?? 44)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(tint.opacity(selected ? 1 : 0.62)).interactive(), in: Capsule())
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityLabel(title)
    }
}

/// Číselník se při nové sehrávce neskládá znovu. Překreslení slotů by jinak spolklo klepnutí.
struct StableManualScorePad: View, Equatable {
    @Binding var multiplier: Int
    var focus: Int? = nil
    var numbers: [Int]? = nil
    var onSelect: () -> Void
    var onHit: (Dart) -> Void

    static func == (lhs: StableManualScorePad, rhs: StableManualScorePad) -> Bool {
        lhs.multiplier == rhs.multiplier && lhs.focus == rhs.focus && lhs.numbers == rhs.numbers
    }

    var body: some View {
        ManualScorePad(
            multiplier: $multiplier,
            focus: focus,
            numbers: numbers,
            onSelect: onSelect,
            onHit: onHit
        )
    }
}

/// Oprava jedné šipky. Stejná plocha jako zápis v zápase: sklo a ta samá klávesnice.
/// Nad klávesnicí nabídne nejpravděpodobnější opravy: u hodu z kamery nebo z dotykového terče pole hned
/// vedle místa dopadu, u hodu z klávesnice sousedy zapsaného pole.
/// Bez `dart` hod doplňuje: slot byl prázdný a vybírá se celé pole.
struct DartEditSheet: View {
    var index: Int
    var dart: Dart?
    /// Stejná sada jako při zápisu. `nil` nechá celou klávesnici.
    var numbers: [Int]? = nil
    /// Doporučené opravy. `nil` = sousedé zapsaného pole.
    var suggested: [Dart]? = nil
    var onPick: (Dart) -> Void
    /// Hod jde označit na fotce terče.
    var onMark: (() -> Void)? = nil
    var onCancel: () -> Void
    @State private var multiplier: Int

    private static let canvas = Color(red: 0.055, green: 0.10, blue: 0.08)

    init(
        index: Int, dart: Dart?, numbers: [Int]? = nil, suggested: [Dart]? = nil,
        onPick: @escaping (Dart) -> Void, onMark: (() -> Void)? = nil, onCancel: @escaping () -> Void
    ) {
        self.index = index
        self.dart = dart
        self.numbers = numbers
        self.suggested = suggested
        self.onPick = onPick
        self.onMark = onMark
        self.onCancel = onCancel
        _multiplier = State(initialValue: dart.map(Self.startingMultiplier) ?? 1)
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(index + 1). ŠIPKA")
                        .font(AppFont.caption(11, weight: .heavy))
                        .tracking(1.0)
                        .foregroundStyle(.white.opacity(0.5))
                    Text(bedName)
                        .font(AppFont.display(28, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 8)
                Button(action: onCancel) {
                    Image(systemName: "xmark")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: Circle())
                .accessibilityLabel("Zrušit")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

            if !presets.isEmpty {
                DartFixChips(presets: presets, offersMiss: false, onPick: onPick)
            }
            if let onMark {
                Button(action: onMark) {
                    Label("Označit na fotce", systemImage: "scope")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: Capsule())
                .accessibilityHint("Ukáže fotku terče, na ní se označí hrot")
            }
            ManualScorePad(
                multiplier: $multiplier,
                focus: dart.flatMap { $0.segment == 0 ? nil : $0.segment },
                numbers: numbers,
                onHit: onPick
            )
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Self.canvas.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
        .presentationBackground(Self.canvas)
    }

    private var bedName: String {
        guard let dart else { return "Doplnit hod" }
        if dart.segment == 0 { return "Mimo" }
        return dart.label
    }

    /// Pole nejblíž místu dopadu. Hod z klávesnice nebo hlasem místo nemá, tam jsou to sousedé zapsaného pole.
    private var presets: [Dart] {
        if let suggested { return suggested }
        guard let dart else { return [] }
        return BoardGeometry.likelyFixes(for: dart, segments: numbers)
    }

    private static func startingMultiplier(for dart: Dart) -> Int {
        if dart.segment == 0 { return 1 }
        if dart.segment == 25 { return min(max(dart.multiplier, 1), 2) }
        return min(max(dart.multiplier, 1), 3)
    }
}

/// Jeden slot aktuálního hodu. Stejný v zápasu i v tréninku.
struct ThrowSlotFace: View {
    var index: Int
    var dart: Dart?
    var note: String? = nil
    var onGlass: Bool = false
    /// Jen čísla bez dlaždice.
    var plain: Bool = false
    /// Kamera si hrotem není jistá: pole je oranžově a s tečkou.
    var unsure: Bool = false
    /// Volný slot, do kterého jde hod doplnit ručně: místo pomlčky plus.
    var adds: Bool = false

    private var slotRadius: CGFloat { onGlass ? 12 : 14 }
    private var ink: Color { onGlass ? .white : ScoringChrome.ink }
    private var compact: Bool { onGlass || plain }

    @Environment(\.throwTextScale) private var scale

    var body: some View {
        if let dart {
            VStack(spacing: plain ? 2 : (onGlass ? 2 : 4)) {
                Text("\(index + 1)")
                    .font(AppFont.caption((compact ? 9 : 10) * scale, weight: .bold))
                    .foregroundStyle(ink.opacity(onGlass ? 0.45 : 0.4))
                Text("\(dart.score)")
                    .font(AppFont.display((plain ? 26 : (onGlass ? 22 : 26)) * scale, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(ink)
                HStack(spacing: 4) {
                    if unsure {
                        Circle().fill(ScoringChrome.amber).frame(width: 6, height: 6)
                    }
                    Text(unsure ? "\(dart.label) · nejisté" : dart.label)
                        .font(AppFont.caption((compact ? 11 : 12) * scale, weight: .bold))
                        .foregroundStyle(unsure ? ScoringChrome.amber : ink.opacity(onGlass ? 0.7 : 0.65))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if !plain {
                    RoundedRectangle(cornerRadius: slotRadius, style: .continuous)
                        .fill(onGlass ? Color.white.opacity(0.10) : ScoringChrome.ink.opacity(0.06))
                }
            }
            .accessibilityLabel(unsure
                ? "\(index + 1). šipka \(dart.label), kamera si není jistá"
                : "\(index + 1). šipka \(dart.label)")
        } else {
            VStack(spacing: plain ? 2 : (onGlass ? 2 : 4)) {
                Text("\(index + 1)")
                    .font(AppFont.caption((compact ? 9 : 10) * scale, weight: .bold))
                    .foregroundStyle(ink.opacity(onGlass ? 0.4 : 0.35))
                // Pomlčka drží výšku slotu i pod plusem, ať lišta při změně neposkočí.
                Text("—")
                    .font(AppFont.display((plain ? 26 : (onGlass ? 22 : 26)) * scale, weight: .bold))
                    .foregroundStyle(ink.opacity(adds ? 0 : (onGlass ? 0.28 : 0.22)))
                    .overlay {
                        if adds {
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(ink.opacity(0.9))
                                .frame(width: 28, height: 28)
                                .background(ink.opacity(0.16), in: Circle())
                        }
                    }
                Text(note ?? (adds ? "přidat ručně" : "\(index + 1). šipka"))
                    .font(AppFont.caption((compact ? 10 : 11) * scale, weight: .semibold))
                    .foregroundStyle(ink.opacity(onGlass ? 0.5 : 0.4))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if !plain {
                    RoundedRectangle(cornerRadius: slotRadius, style: .continuous)
                        .fill(
                            onGlass
                                ? Color.white.opacity(note != nil ? 0.12 : 0.07)
                                : ScoringChrome.aiTipSoft.opacity(note != nil ? 0.55 : 0.35)
                        )
                }
            }
            .accessibilityLabel(note.map { "\(index + 1). šipka, \($0)" } ?? "\(index + 1). šipka volná")
            .accessibilityAddTraits(adds ? .isButton : [])
        }
    }
}

/// Bílý rám terče, stejný při hře i po odhodu.
struct ScoringDartboard: View {
    var marks: [Dart]
    var interactive: Bool
    /// Další doporučená šipka. Na terči se rozsvítí jen to pole.
    var suggestion: Dart? = nil
    var markBeds = false
    var onHit: (Dart) -> Void = { _ in }
    @Environment(\.scoreBoardSide) private var side

    var body: some View {
        TouchDartboard(marks: marks, interactive: interactive, suggestion: suggestion, markBeds: markBeds, onHit: onHit)
            .allowsHitTesting(interactive)
            .frame(maxWidth: side ?? 420)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

/// Značky cricketu. Čísla jdou ve sloupcích, ať tabulka nezabere výšku terče.
struct CricketMarksCard: View {
    var names: [String]
    var marksByPlayer: [[Int: Int]]
    var numbers: [Int]
    var active: Int?

    var body: some View {
        let wide = numbers.count > 8
        return marksTable(compact: wide)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Značky cricketu")
    }

    private func marksTable(compact: Bool) -> some View {
        let table = VStack(spacing: 6) {
            HStack(spacing: 2) {
                Color.clear.frame(width: 52, height: 1)
                ForEach(numbers, id: \.self) { number in
                    Text(number == 25 ? "B" : "\(number)")
                        .font(AppFont.caption(12, weight: .bold))
                        .foregroundStyle(ScoringChrome.ink.opacity(0.45))
                        .frame(maxWidth: compact ? nil : .infinity)
                        .frame(minWidth: compact ? 28 : 0)
                }
            }
            ForEach(names.indices, id: \.self) { index in
                HStack(spacing: 2) {
                    Text(shortName(names[index]))
                        .font(AppFont.caption(11, weight: .bold))
                        .foregroundStyle(index == active ? ScoringChrome.coral : ScoringChrome.ink.opacity(0.7))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(width: 52, alignment: .leading)
                    ForEach(numbers, id: \.self) { number in
                        let marks = marksByPlayer.indices.contains(index) ? marksByPlayer[index][number, default: 0] : 0
                        Text(Self.symbol(marks))
                            .font(AppFont.body(16, weight: .bold))
                            .foregroundStyle(marks >= 3 ? ScoringChrome.green : ScoringChrome.ink.opacity(0.72))
                            .frame(maxWidth: compact ? nil : .infinity, minHeight: 26)
                            .frame(minWidth: compact ? 28 : 0)
                            .accessibilityLabel("\(names[index]), \(number == 25 ? "bull" : "\(number)"), \(min(marks, 3)) zásahy")
                    }
                }
            }
        }
        return Group {
            if compact {
                ScrollView(.horizontal, showsIndicators: false) { table }
            } else {
                table
            }
        }
    }

    private func shortName(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > 7 else { return trimmed }
        return String(trimmed.prefix(6))
    }

    private static func symbol(_ marks: Int) -> String {
        ["—", "/", "×", "⊗"][min(3, max(0, marks))]
    }
}

/// Postup Kolem hodin. Stejná bílá karta jako značky cricketu.
struct ClockProgressStrip: View {
    /// 1…20 je číslo, 21 je bull, 22 znamená uzavřeno.
    var current: Int
    var rule: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(rule.uppercased())
                .font(AppFont.caption(11, weight: .heavy))
                .tracking(0.6)
                .foregroundStyle(ScoringChrome.ink.opacity(0.45))
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(1...21, id: \.self) { step in
                            chip(step)
                                .id(step)
                        }
                    }
                }
                .onAppear { proxy.scrollTo(min(max(current, 1), 21), anchor: .center) }
                .onChange(of: current) { _, step in
                    withAnimation(.easeInOut(duration: 0.25)) {
                        proxy.scrollTo(min(max(step, 1), 21), anchor: .center)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        if current >= 22 { return "Kolem hodin, všech 21 cílů hotovo. \(rule)" }
        let place = current >= 21 ? "bull" : "\(current)"
        let done = min(21, max(0, current - 1))
        return "Kolem hodin, cíl \(place), hotovo \(done) z 21. \(rule)"
    }

    private func chip(_ step: Int) -> some View {
        let now = step == current && current <= 21
        let done = step < current
        return Text(step == 21 ? "B" : "\(step)")
            .font(AppFont.caption(12, weight: now ? .heavy : .bold))
            .foregroundStyle(now ? Color.white : ScoringChrome.ink.opacity(done ? 0.85 : 0.32))
            .frame(width: now ? 34 : 26, height: 32)
            .background(now ? ScoringChrome.coral : ScoringChrome.ink.opacity(done ? 0.08 : 0.04), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
