# iPad rozhraní, část 1

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Uživatel dal pokyn stavět, plán se provádí rovnou v této session.

**Goal:** Navigace, Domů, příprava hry a zápas využijí celý iPad a zvládnou každou velikost okna.

**Architecture:** Hranice rozložení jsou čisté funkce v jednom souboru a mají testy. Obrazovky je jen čtou. Přechod mezi rozloženími zachová identitu pohledů (`Layout`, `AnyLayout`), takže se stav neztratí.

**Tech Stack:** SwiftUI, iOS 27, Swift Testing.

**Spec:** docs/superpowers/specs/2026-12-26-ipad-interface-design.md

## Global Constraints
- iPhone se nemění, ani na šířku (výška okna pod 560 bodů = iPhone na šířku).
- Bez nových závislostí. Komentáře a texty česky.
- `MatchView` a `SetupView` nesmí narůst v jednom `body` (na iPhonu je zásobník 1 MB).

## Review Focus
1. Změna šířky okna během zápasu: rozjeté kolo a kamera pokračují.
2. Zúžení okna s vybranou Kariérou: záložka zůstane, neskočí na Domů.
3. 3 a 4 hráči nebo skóre 1001 na šířku: číslice se vejdou.
4. iPad mini na šířku (1133×744) a polovina displeje (asi 600 bodů): nic se neořízne.
5. Otočení a hned otevření přípravy hry se zapnutou přístupností: nezamrzne.

### Task 1: Hranice rozložení
**Files:** Create `Dartiqo/Design/WideLayout.swift`, Test `DartiqoTests/WideLayoutTests.swift`

**Produces:**
- `WideLayout.homeColumns(width: CGFloat, tall: Bool) -> Int` (1, 2 od 700, 3 od 1080; `tall == false` vždy 1)
- `WideLayout.isRoomy(_ size: CGSize) -> Bool` (šířka ≥ 600 a výška ≥ 560)
- `WideLayout.setupColumns(width: CGFloat, tall: Bool) -> Int` (2 od 900)
- `MatchLayoutMetrics(size: CGSize, players: Int)` s `splits: Bool`, `scoreColumns: Int`, `scoreFont: CGFloat`, `panelHeight: CGFloat?`, `padRow: CGFloat?`
- [ ] Testy: iPhone 402×780 a 956×440 dají dnešní hodnoty (72, nil, `splits == false`); iPad 1210×750 a mini 1133×660 `splits == true`; 834×1110 `splits == false` a font > 72; číslice se vejdou do šířky panelu pro 1–4 hráče.
- [ ] Implementace, testy projdou, commit.

### Task 2: Navigace
**Files:** Modify `RootView.swift`, `AppStore.swift` (`AppSection`), `SocialSwitch.swift`, `IslandRefresh.swift`, `IslandToast.swift`, `MatchExitFlow.swift`, zavírací tlačítka `RankedHomeView`, `OnlineHomeView`
- [ ] `.tabViewStyle(.sidebarAdaptable)`, `TabSection("Hrát")`; v úzkém okně jsou položky skryté kromě právě vybrané.
- [ ] Ranked a Online v záložce bez zavíracího tlačítka. Fantasy má vlastní lištu, zatím se otevře přes celý displej.
- [ ] Vlna do Social vychází z lišty nahoře. Kapka obnovy a potvrzení se středí podle okna.
- [ ] Ověřit v simulátoru, commit.

### Task 3: Domů
**Files:** Modify `HomeView.swift`, Create `Dartiqo/Features/Home/HomeColumns.swift` (`struct HomeColumns: Layout`, tři podřízené pohledy: hrát, přehled, další)
- [ ] 1 sloupec = dnešní pořadí a mezery; 2 = hrát a další vlevo, přehled vpravo; 3 = vedle sebe.
- [ ] Ověřit 1, 2 a 3 sloupce, commit.

### Task 4: Příprava hry
**Files:** Modify `SetupView.swift`, `BotPickerSheet.swift`, `HeadToHeadPregameView.swift`
- [ ] Spodní lišta drží šířku obsahu a pod ní neprosvítá text. Kroky ve dvou sloupcích od 900 bodů.
- [ ] List s botem ukáže posuvník bez posouvání.
- [ ] Ověřit celý průchod, commit.

### Task 5: Zápas
**Files:** Modify `MatchView.swift`, `ScoringChrome.swift`
- [ ] `live(_:)` přes `AnyLayout`, velikosti z `MatchLayoutMetrics`, výška tlačítek přes `EnvironmentValues.scorePadRow`.
- [ ] Ověřit čísla, terč, součet, hlas, bota, 1–4 hráče, obě orientace a otočení uprostřed kola, commit.

### Task 6: Závěrečné ověření
- [ ] Otočení a otevření přípravy opakovaně se zapnutou přístupností, měřit CPU.
- [ ] iPhone: Domů, příprava a zápas vypadají jako předtím.
- [ ] Celá sada testů. 6 testů (TrainingEngine, BotEngine, GameEngine) padá už na čistém základu.
- [ ] `graphify update .`
