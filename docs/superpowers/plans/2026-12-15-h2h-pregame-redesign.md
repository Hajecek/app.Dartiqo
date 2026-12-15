# Head-to-Head před zápasem — implementační plán

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Přepsat `HeadToHeadPregameView` na celoplošnou obrazovku (žlutá → černá, tečky jen nahoře), se srovnáním v číslech a animovaným vlastním grafem.

**Architecture:** Čísla počítá čistý typ `H2HPregameStats` v `Core/Game` (testovaný). Graf je vlastní `Shape` s Catmull-Rom křivkou a animací `trim`. Pohled se přesune do vlastního souboru a jeho veřejné rozhraní zůstává, takže volající v `SetupView` se nemění.

**Tech Stack:** SwiftUI (iOS 26, `glassEffect`), XCTest.

**Spec:** `docs/superpowers/specs/2026-12-15-h2h-pregame-redesign-design.md`

## Global Constraints

- Barvy: ty = `Theme.brand`, soupeř = `.white`, prohra = `Color(red: 1, green: 0.36, blue: 0.33)` (stejná jako `h2hLoss`). Horší hodnota v řádku má opacity 0.42.
- Gradient pozadí: zastávky `HomeHeroBackground` (brand 0 → (0.93,0.82,0) 0.12 → (0.62,0.5,0) 0.3 → (0.24,0.18,0) 0.48 → (0.06,0.05,0) 0.62 → black 0.72), roztažené na výšku obrazovky.
- Tečky: `HomeDots`, ale na žluté černé (opacity ~0.16) a jen v horní části za hráči, maskované eliptickým radiálním gradientem.
- Auto-start 6 s (`reduceMotion` 1.2 s). Ruční režim (`automatic: false`) čeká na klepnutí jako dnes.
- `HeadToHeadPregameView(series:myName:myPhoto:theirPhoto:onContinue:onCancel:automatic:)`: podpis beze změny.
- Texty česky, kapitálky s `kerning`, čísla `monospacedDigit()`.
- Build: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Dartiqo.xcodeproj -scheme Dartiqo -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath <scratchpad>/dd build -quiet`. Testy: totéž s `test -parallel-testing-enabled NO -only-testing:DartiqoTests/H2HPregameStatsTests`. `xcodebuild` se po testech může zaseknout, proto výsledek čti ze souhrnného řádku. 6 testů (TrainingEngine, BotEngine, GameEngine) padá už na čistém základu.
- Projekt používá synchronizované složky Xcode, takže nové soubory není potřeba přidávat do pbxproj.
- Po úpravách kódu spustit `graphify update .`.

## Review Focus

- Série jen s cricketem nebo bez hodů (zadávání součtem): graf přejde na vývoj bilance a řádky bez dat zmizí, nic nepadá na dělení nulou.
- První zápas proti příteli: řádky soupeře ukazují „—“ a nic není zvýrazněné jako lepší. Graf jen tvoje forma, bez referenční čáry.
- Hráč bez jediného X01 zápasu, první zápas: karta grafu není a karta srovnání nesmí být prázdná. Bez řádků se nezobrazí ani ona.
- Remízy: úspěšnost počítat jen z rozhodnutých zápasů (`myWinRate`), u 0 rozhodnutých pruh úspěšnosti skrýt.
- Malý displej (iPhone SE / 17e): nic se nepřekrývá s tlačítkem. Když chybí místo, nejdřív zmizí řádek „Prvních 9“.

---

### Task 1: Čísla pro obrazovku (`H2HPregameStats`)

**Files:**
- Create: `Dartiqo/Core/Game/H2HPregameStats.swift`
- Modify: `Dartiqo/Core/Game/HeadToHead.swift` (nová metoda `matchAverages(me:)` vedle `formPoints`)
- Modify: `Dartiqo/Core/Bot/Bot.swift` (nové `matchAverage`, `checkoutRate`)
- Test: `DartiqoTests/H2HPregameStatsTests.swift`

**Interfaces:**
- Produces:
  ```swift
  // Bot.swift, BotLevel
  /// Očekávaný průměr celého legu: targetAverage minus cena zavírání (6 bodů na úrovni 1 → 13 na úrovni 20, lineárně).
  public var matchAverage: Double
  public var checkoutRate: Double        // tuning.targetDoubleHit * 100

  // HeadToHead.swift
  public struct H2HMatchAverage: Equatable { public var mine: Double; public var theirs: Double; public var outcome: H2HOutcome }
  /// Jen X01 zápasy, kde oba hráči hodili aspoň jednu šipku. Od nejstaršího.
  public func matchAverages(me: UUID) -> [H2HMatchAverage]

  // H2HPregameStats.swift
  public enum H2HValueFormat { case decimal, percent, integer, perLeg }
  public enum H2HBetter { case mine, theirs }
  public struct H2HCompareRow: Identifiable, Equatable {
      public enum Kind: String { case average, first9, checkout, oneEighties, oneEightiesPerLeg }
      public var kind: Kind
      public var title: String           // "PRŮMĚR", "PRVNÍCH 9", "CHECKOUT", "180", "180 / LEG"
      public var mine: Double?
      public var theirs: Double?
      public var format: H2HValueFormat
      public var id: String { kind.rawValue }
      public var better: H2HBetter?       // vyšší vyhrává; nil při rovnosti nebo chybějící hodnotě
  }
  public struct H2HChart: Equatable {
      public enum Kind { case averages, record, form }
      public var kind: Kind
      public var mine: [Double]
      public var theirs: [Double]         // u .form prázdné
      public var outcomes: [H2HOutcome]   // u .form prázdné
      public var reference: Double?       // u .form proti botovi jeho matchAverage
  }
  public struct H2HPregameStats: Equatable {
      public var isDebut: Bool
      public var winShare: Double?        // myWinRate; nil když 0 rozhodnutých
      public var rows: [H2HCompareRow]
      public var chart: H2HChart?
      /// reference − průměr formy; jen u .form s referencí. Kladné = chybí.
      public var gapToReference: Double?
      public static func make(series: HeadToHead, me: UUID, allMatches: [Match]) -> H2HPregameStats
  }
  ```

Pravidla pro `make`:
- **Odehraná série:** řádky z `series.side(me:mine:)`: průměr (`average`), prvních 9 (`first9`), checkout (`checkout.percentage`) a 180 (`oneEighties`, jen když série obsahuje X01). Řádek, kde chybí obě hodnoty, vypadne. Graf je `.averages` z `matchAverages`, když má aspoň 2 body. Jinak `.record` z `formPoints` (`myWins` / `theirWins` jako Double, `outcomes` z `outcomesChronological`), když `played >= 2`. Jinak nil.
- **Debut (`played == 0`):** forma = posledních 10 dokončených X01 zápasů s hráčem `me` ze `allMatches` podle `completedAt ?? createdAt`, od nejstaršího. Průměr zápasu = součet `credited` × 3 / počet šipek mých návštěv, zápasy s 0 šipkami se přeskočí. Řádky: průměr (mine = průměr formy), checkout (mine = sloučené `CheckoutStats` formy), 180 / leg (mine = 180 ve formě / součet legů odehraných ve formě, tedy `states.map(\.legs).reduce(+)`). Hodnoty `theirs` dodá u bota `BotLevel.get(level)`: `matchAverage`, `checkoutRate`, `oneEightiesPerLeg`. Jinak nil. Graf `.form`, když má forma aspoň 2 body, s `reference` = `matchAverage` bota. Když forma chybí, `rows` jsou prázdné.

- [ ] **Step 1: Napsat padající testy** v `DartiqoTests/H2HPregameStatsTests.swift` (helper `match(...)` po vzoru `HeadToHeadTests`, s návštěvami):
  - `testRivalryRowsCompareBothSides`: 2 X01 zápasy proti příteli, mé návštěvy 60/60/60 (3 šipky), jeho 30. `rows.first { $0.kind == .average }?.mine == 60`, `theirs == 30`, `better == .mine`.
  - `testRivalryChartUsesPerMatchAverages`: 3 X01 zápasy, `chart?.kind == .averages`, `chart?.mine.count == 3`, `outcomes` odpovídají vítězům od nejstaršího.
  - `testCricketOnlySeriesFallsBackToRecord`: 2 zápasy `mode: .cricket`, `chart?.kind == .record`, `rows.contains { $0.kind == .average } == false`.
  - `testWinShareNilWithOnlyDraws`: 2 remízy, `winShare == nil`.
  - `testDebutAgainstBotUsesFormAndTargets`: `HeadToHead.empty(... botLevel: 7)`, `allMatches` = 3 mé X01 zápasy proti jiným soupeřům. `isDebut`, `chart?.kind == .form`, `chart?.mine.count == 3`, `chart?.reference == BotLevel.get(7).matchAverage`, řádek průměru `theirs == BotLevel.get(7).matchAverage`, `gapToReference` = reference − průměr formy.
  - `testDebutAgainstFriendHasNoOpponentNumbers`: `.empty(key: .person(friend))`, všechny `rows` mají `theirs == nil` a `better == nil`, `chart?.reference == nil`.
  - `testDebutWithoutX01HasNothing`: `allMatches` prázdné, `rows.isEmpty`, `chart == nil`.
  - `testFormKeepsLastTenOldestFirst`: 12 X01 zápasů s rostoucím `completedAt` a průměrem 1…12. `chart?.mine == [3...12]`.
  - `testBotMatchAverageSubtractsCheckoutCost`: `BotLevel.get(1).matchAverage == BotDifficulty.level(1).targetAverage - 6`, u úrovně 20 minus 13 (accuracy 0.001).
- [ ] **Step 2: Spustit testy.** Očekává se FAIL kvůli kompilaci (typy neexistují).
- [ ] **Step 3: Implementovat** `BotLevel.matchAverage` / `checkoutRate`, `HeadToHead.matchAverages(me:)` (indexy hráčů přes existující `index(in:me:mine:)`) a `H2HPregameStats.make` podle pravidel výše.
- [ ] **Step 4: Spustit testy.** Očekává se, že všechny testy v `H2HPregameStatsTests` i `HeadToHeadTests` projdou.
- [ ] **Step 5: Commit** `Head-to-Head pregame: stats for the new screen`.

### Task 2: Vlastní graf (`H2HCurve` + `H2HLineChart`)

**Files:**
- Create: `Dartiqo/Features/Stats/H2HLineChart.swift`
- Test: `DartiqoTests/H2HPregameStatsTests.swift` (test geometrie)

**Interfaces:**
- Consumes: `H2HChart` (Task 1)
- Produces:
  ```swift
  enum H2HCurve {
      /// Body rozložené rovnoměrně po šířce `rect`, hodnoty mapované na výšku podle `range` (nahoře maximum).
      static func points(_ values: [Double], range: ClosedRange<Double>, in rect: CGRect) -> [CGPoint]
      /// Hladká křivka Catmull-Rom → kubické Bézierky (kontrolní body p1 + (p2 − p0)/6, p2 − (p3 − p1)/6).
      static func smooth(_ points: [CGPoint]) -> Path
      /// Schody pro .record: vodorovně, pak svisle.
      static func steps(_ points: [CGPoint]) -> Path
  }
  struct H2HLineChart: View {
      var chart: H2HChart
      var opponentName: String
      var revealed: Bool          // false → true spustí kreslení
  }
  ```
- Vzhled (podle náhledu, varianta 1): výška plochy grafu 100 pt. Tři jemné vodorovné linky (bílá 0.06). Moje křivka `Theme.brand` 2.8 pt s plochou pod ní (gradient brand 0.35 → 0). Soupeřova bílá 0.75, 2 pt. Na konci kolečka s černým okrajem a štítky-kapsle s poslední hodnotou (moje žlutá, soupeřova bílá, černý text, formát 1 desetinné místo, u `.record` celé číslo). Pod body kolečka V/P/R (`H2HOutcome.short`, žlutá / červená / bílá 0.45). U `.form` s referencí bílá čárkovaná čára (dash 4,4) a štítek „<JMÉNO> 60.0“ vlevo nad ní. Rozsah osy = min…max ze všech hodnot a reference ± 8 % rezerva.
- Animace: křivky `trim(from: 0, to: revealed ? 1 : 0)`, `.easeOut(duration: 1.4)` (soupeřova se zpožděním 0.1 s). Plocha, štítky a kolečka se objeví opacity až po 1.0 s. Při `reduceMotion` se vše ukáže hned.

- [ ] **Step 1: Napsat padající test** `testCurvePointsSpanRectAndInvertY`: `H2HCurve.points([0, 10], range: 0...10, in: CGRect(x: 0, y: 0, width: 100, height: 50))` vrací `[(0, 50), (100, 0)]`. Jedna hodnota → jeden bod uprostřed šířky.
- [ ] **Step 2: Spustit test.** Očekává se FAIL kvůli kompilaci.
- [ ] **Step 3: Implementovat `H2HCurve` a `H2HLineChart`** + `#Preview` pro `.averages`, `.record` a `.form`.
- [ ] **Step 4: Spustit test a build.** Očekává se PASS a `** BUILD SUCCEEDED **`.
- [ ] **Step 5: Commit** `Head-to-Head pregame: animated line chart`.

### Task 3: Nová obrazovka před zápasem

**Files:**
- Create: `Dartiqo/Features/Stats/HeadToHeadPregameView.swift` (přesun + přepis)
- Modify: `Dartiqo/Features/Stats/HeadToHeadView.swift`: odstranit starý `HeadToHeadPregameView` (ř. ~351–697) a `debutReveal` (ř. ~699–707). Sdílené privátní pomocníky, které nový soubor potřebuje (`h2hLoss`, `h2hCount`), převést na `fileprivate` → `internal`.
- Modify: `Dartiqo/Design/PreviewSupport.swift`, jen pokud se tam pregame používá.

**Interfaces:**
- Consumes: `H2HPregameStats.make(series:me:allMatches:)`, `H2HLineChart`, `HomeDots`, `Avatar`, `BotLevel.get(_:).photo`
- Produces: `HeadToHeadPregameView`, podpis beze změny.

Rozvržení (shora, `maxWidth: 560`, bez scrollu):
1. Pozadí: `LinearGradient` se zastávkami z Global Constraints přes celou obrazovku. Při nástupu se odkryje shora (mask výšky 0 → plná, `.easeOut(1.1)`). Dvě záře jako v `HomeHeroBackground` (oranžová 0.45 vpravo nahoře, světle žlutá 0.45 vlevo nahoře), plují `repeatForever`. Tečky jen v pásu ~190 pt nahoře, mask `RadialGradient`/elipsa.
2. Kapitálky nahoře: `HEAD-TO-HEAD · <config.mode.shortTitle> · N ZÁPASŮ` (počet přes `h2hCount`), u debutu `✦ PREMIÉRA`, černě 0.55.
3. Řada: avatar ty 58 pt (černý okraj 3, prstenec brand 2) · skóre `myWins:theirWins` (expanded black 44, dvojtečka 0.3) a pod ním černá kapsle `↑ VEDEŠ` / `↓ PROHRÁVÁŠ` (šipka v červeném kolečku) / `= VYROVNÁNO` · avatar soupeř (prstenec bílý). U debutu `0:0` a kapsle `PRVNÍ VZÁJEMNÝ ZÁPAS`. Jména pod avatary (expanded 11, černě). Bot má kapsli `Lv.N`. Ghost a bot mají fotky jako dnes (`opponentAsset`, `theirPhoto`).
4. Karta srovnání (tmavé sklo `glassEffect(.regular.tint(.black.opacity(0.55)))`, roh 20): u série nahoře úspěšnost `63 %` žlutě vlevo a `37 %` bíle vpravo (horší ztlumená), mezi nimi popisek a pod nimi rozdělený pruh 8 pt (žlutá : bílá podle `winShare`). Skryje se, když je `winShare` nil. Pod tím řádky `H2HCompareRow`: hodnota vlevo (brand), uprostřed popisek a dva pruhy rostoucí od středu ven (délka = hodnota / max(obě)), hodnota vpravo (bílá). Horší strana má opacity 0.42, `nil` se zobrazí jako „—“. U debutu je nad řádky hlavička `TVOJE FORMA … <JMÉNO SOUPEŘE>`.
5. Karta grafu: nadpis podle druhu (`PRŮMĚR V ZÁPASECH` / `VÝVOJ BILANCE` / `TVŮJ PRŮMĚR · POSLEDNÍCH N`) a legenda `● Ty ● <jméno>`. Pod ní `H2HLineChart`. U `.form` s `gapToReference` věta „Na <jméno> ti chybí X bodu.“ (> 0), jinak „Jsi nad jeho úrovní o X bodu.“ (1 desetinné místo, česká čárka přes `formatted`). Bez grafu karta zmizí.
6. Spodní lišta jako dnes (`bottomBar`), plnění 6 s.

Pořadí animací (vše přes jeden `@State appeared` a zpoždění, `reduceMotion` = bez pohybu): pozadí 0.1 s, avatary zboku (offset ±60) 0.5 s, skóre pop 0.8 s, karta srovnání zdola 1.0 s, pruhy rostou 1.15–1.4 s, karta grafu 1.25 s, graf `revealed` 1.5 s.

Accessibility: zachovat současný `accessibilityLabel` a doplnit úspěšnost a průměry („Průměr 58,4 proti 52,1“).

- [ ] **Step 1: Přesunout a přepsat pohled** podle rozvržení. Statistiky počítat jednou v `body` přes `H2HPregameStats.make(series:me:allMatches: store.matches)`, `me = store.profile?.id`.
- [ ] **Step 2: Doplnit `#Preview`** pro sérii proti příteli (s X01 návštěvami), debut proti botovi úrovně 7 a debut proti příteli. Data přes `PreviewSupport`, pokud tam je vhodný store, jinak inline.
- [ ] **Step 3: Build.** Očekává se `** BUILD SUCCEEDED **` bez nových varování v dotčených souborech.
- [ ] **Step 4: `graphify update .`** a commit `Head-to-Head pregame: full-screen redesign with stats and chart`.

### Task 4: Ověření v simulátoru

- [ ] **Step 1:** Spustit appku v simulátoru (iPhone 18 Pro), založit zápas 501 proti botovi úrovně 7 a projít los. Ověřit debut obrazovku: pořadí animací, graf se nakreslí a tlačítko se plní 6 s.
- [ ] **Step 2:** Odehrát nebo mít v datech sérii proti stejnému botovi a ověřit obrazovku vzájemných zápasů.
- [ ] **Step 3:** Stejné na nejmenším dostupném iPhonu. Nic se nesmí překrývat s tlačítkem, případně ubrat „Prvních 9“ podle Review Focus.
- [ ] **Step 4:** Zapnout Reduce Motion a ověřit, že vše naskočí hned a auto-start trvá 1.2 s.
