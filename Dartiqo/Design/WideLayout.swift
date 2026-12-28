import SwiftUI

/// Hranice rozložení pro velká okna. Rozhoduje velikost okna, ne typ zařízení,
/// takže stejně funguje iPad na výšku, na šířku, ve Split View i v plovoucím okně.
enum WideLayout {
    /// Pod touhle výškou je to iPhone na šířku nebo nízké okno: zůstává jeden sloupec.
    static let tallEnough: CGFloat = 560

    static func isRoomy(_ size: CGSize) -> Bool {
        size.width >= 600 && size.height >= tallEnough
    }

    /// Domů: jeden sloupec na telefonu, dvě poloviny na výšku, velké Hrát na celou šířku iPadu.
    nonisolated static func home(width: CGFloat, tall: Bool) -> HomeArrangement {
        guard tall, width >= 700 else { return .phone }
        return width >= 1080 ? .wide : .tall
    }

    /// Fantasy, Kariéra a Turnaje: karty vedle sebe, až když na velkou část zbude aspoň 500 bodů.
    nonisolated static func page(width: CGFloat, tall: Bool) -> PageShape {
        guard tall, width >= 700 else { return .phone }
        return width >= 860 ? .wide : .tall
    }

    /// Nejmenší výška stránky pod lištami, aby šlo o velké okno.
    nonisolated static let pageHeight: CGFloat = 480

    /// Příprava hry: dva sloupce, až když má každý aspoň šířku telefonu.
    static func setupColumns(width: CGFloat, tall: Bool) -> Int {
        tall && width >= 900 ? 2 : 1
    }

    /// Kde se seznam a detail otevírají jako dva sloupce. O tom, jestli jsou zrovna vedle sebe, rozhoduje
    /// šířka okna. iPhone zůstává u jednoho sloupce i na šířku, kde by ho systém u velkých modelů rozdělil.
    @MainActor static let usesColumns = UIDevice.current.userInterfaceIdiom == .pad

    /// Záložky jsou nahoře uprostřed lišty (iPad v širším okně), ne dole jako na iPhonu.
    @MainActor static func tabsOnTop(_ width: UserInterfaceSizeClass?) -> Bool { usesColumns && width == .regular }

    /// Šířka seznamu vedle detailu: jako telefon, ať se nekrátí jména. Když by na detail zbylo
    /// méně než 450 bodů, seznam se zúží.
    static func listColumn(width: CGFloat) -> CGFloat {
        min(400, max(340, (width - 450).rounded(.down)))
    }

    /// Nejširší sloupec karet a textu na iPadu, ať se řádky dobře čtou.
    static let readable: CGFloat = 700

    /// Nejširší bublina chatu na iPadu. Na iPhonu ji drží šířka obrazovky.
    static let bubble: CGFloat = 460
}

extension View {
    /// Obsah uprostřed v čitelné šířce. V úzkém okně nic nemění a na iPhonu se rámeček nepřidá.
    @ViewBuilder
    func readableWidth(_ limit: CGFloat = WideLayout.readable) -> some View {
        if WideLayout.usesColumns {
            frame(maxWidth: limit)
                .frame(maxWidth: .infinity)
        } else {
            self
        }
    }
}

extension View {
    /// Na iPadu malý titulek v liště: obsah stojí uprostřed a velký nadpis by zůstal sám u levého kraje.
    @ViewBuilder
    func smallTitleOnPad() -> some View {
        if WideLayout.usesColumns { navigationBarTitleDisplayMode(.inline) } else { self }
    }
}

/// Velikosti zápasu pro dané okno. Na šířku stojí skóre vedle zápisu a číslice berou všechno volné místo,
/// protože iPad bývá na stojanu u terče a čte se od čáry. Na telefonu vrací dnešní hodnoty.
struct MatchLayoutMetrics: Equatable {
    /// Jméno, odznaky a okraje panelu hráče kolem číslic.
    static let panelChrome: CGFloat = 100
    /// Řádek stavu, řádek šipek a mezery kolem nich.
    static let strips: CGFloat = 166
    /// Na šířku je řádek šipek vyšší, ať se čte od čáry.
    static let wideStrips: CGFloat = 190
    /// Mezery mezi řadami číselníku.
    static let padGaps: CGFloat = 40
    static let barHeight: CGFloat = 66
    /// Šířka jedné číslice vůči velikosti písma.
    private static let digit: CGFloat = 0.66
    /// Výška řádku číslic vůči velikosti písma.
    private static let line: CGFloat = 80.0 / 72.0
    /// Na šířku se ořízne prázdné místo nad a pod číslicemi (`digitTrim`), takže vyjdou větší.
    private static let tightLine: CGFloat = 0.92

    /// Skóre vlevo, zápis vpravo.
    private(set) var splits = false
    private(set) var scoreColumns: Int
    /// Panely jsou ve víc řadách: značka „na tahu“ patří na bok panelu, spodní hrana by ukázala na jiného hráče.
    private(set) var marksRow = false
    private(set) var scoreFont: CGFloat = 72
    private(set) var scoreHeight: CGFloat = 80
    private(set) var nameFont: CGFloat = 14
    /// Zvětšení průměrů a řádku šipek.
    private(set) var textScale: CGFloat = 1
    /// Výška řádku stavu a řádku šipek při tomhle zvětšení.
    var stripsHeight: CGFloat { textScale > 1 ? Self.wideStrips : Self.strips }
    /// O kolik se číslice roztáhnou přes svůj řádek nahoře i dole.
    var digitTrim: CGFloat { splits ? scoreFont * 0.14 : 0 }
    /// Výška řady číselníku. `nil` nechá velikosti pro telefon.
    private(set) var padRow: CGFloat?
    /// Největší strana terče. `nil` nechá velikost pro telefon.
    private(set) var boardSide: CGFloat?
    /// Číselník součtu zůstane v zápase stát i v krátké pauze po kole. Ve velkém okně by po něm zbyla prázdná půlka, na telefonu ustoupí.
    var keepsTotalPad: Bool { boardSide != nil }
    private(set) var scoreWidth: CGFloat
    private(set) var inputWidth: CGFloat

    /// `extra` je výška řádků navíc: tabulka cricketu, živá čísla, souboj s ghostem.
    init(size: CGSize, players: Int, extra: CGFloat = 0) {
        let players = max(1, players)
        scoreColumns = min(2, players)
        scoreWidth = max(0, min(size.width, 780) - 32)
        inputWidth = scoreWidth
        guard WideLayout.isRoomy(size) else { return }
        defer { marksRow = players > scoreColumns }
        if size.width >= 900, size.width > size.height {
            split(size, players: players, extra: extra)
        } else {
            stack(size, players: players, extra: extra)
        }
    }

    private mutating func split(_ size: CGSize, players: Int, extra: CGFloat) {
        splits = true
        nameFont = 20
        let inner = size.width - 32 - 24
        scoreWidth = (inner * 0.46).rounded(.down)
        inputWidth = inner - scoreWidth
        textScale = 1.35
        var best = bestSplit(size, players: players, extra: extra)
        if best.height < 80 {
            // Cricket se čtyřmi hráči na iPadu mini: místo pro číslice dá menší řádek šipek.
            textScale = 1
            best = bestSplit(size, players: players, extra: extra)
        }
        scoreColumns = best.columns
        scoreFont = max(44, best.font.rounded(.down))
        scoreHeight = max(46, best.height.rounded(.down))
        padRow = min(104, ((size.height - Self.barHeight - Self.padGaps - 28) / 6).rounded(.down))
        boardSide = min(inputWidth, size.height - Self.barHeight - 40)
    }

    /// Kolik sloupců dá větší číslice: dva hráči pod sebou, čtyři ve čtverci.
    private func bestSplit(_ size: CGSize, players: Int, extra: CGFloat) -> (columns: Int, height: CGFloat, font: CGFloat) {
        let options = (1...min(2, players)).map { columns -> (columns: Int, height: CGFloat, font: CGFloat) in
            let rows = CGFloat((players + columns - 1) / columns)
            let height = max(0, (size.height - stripsHeight - extra) / rows - Self.panelChrome)
            let width = scoreWidth / CGFloat(columns) - 32
            return (columns, height, min(height / Self.tightLine, width / (Self.digit * 3)))
        }
        return options.max { $0.font < $1.font } ?? (1, 80, 72)
    }

    private mutating func stack(_ size: CGSize, players: Int, extra: CGFloat) {
        let rows = CGFloat((players + scoreColumns - 1) / scoreColumns)
        let free = size.height - Self.barHeight - Self.strips - extra
        let slack = free - (44 * 6 + Self.padGaps) - rows * (80 + Self.panelChrome)
        if slack > 0 {
            // Půlku volného místa dostanou číslice, dokud stačí šířka panelu. Zbytek vyšší tlačítka.
            let widest = (scoreWidth / CGFloat(scoreColumns) - 32) / (Self.digit * 3)
            scoreHeight = max(80, min(80 + slack * 0.5 / rows, widest * Self.line).rounded(.down))
            scoreFont = max(72, (scoreHeight / Self.line).rounded(.down))
            padRow = 44 + min(48, ((slack - (scoreHeight - 80) * rows) / 6).rounded(.down))
        }
        boardSide = max(420, min(scoreWidth, free - rows * (scoreHeight + Self.panelChrome) - 24))
    }
}

extension EnvironmentValues {
    /// Výška řady číselníku v zápase. `nil` = velikosti pro telefon.
    @Entry var scorePadRow: CGFloat?
    /// Zvětšení textu v řádku šipek.
    @Entry var throwTextScale: CGFloat = 1
    /// Největší strana terče při zápisu. `nil` = velikost pro telefon.
    @Entry var scoreBoardSide: CGFloat?
    /// Modul otevřený jako záložka nemá co zavírat: místo zavření přepne na Domů. `nil` = otevřený přes obrazovku.
    @Entry var closeModule: (() -> Void)?
}
