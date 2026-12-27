# iPad rozhraní, část 2

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Návrh je schválený, plán se provádí rovnou v této session.

> **Změna 27. 12.:** uživatel rozdělený Social nechce. Úkoly 3 a 4 v podobě se sloupci neplatí, Zprávy a Social mají zase běžnou navigaci (viz „Úkol 6“). Moje hry zůstávají se seznamem a detailem vedle sebe.

**Goal:** Moje hry, Zprávy a Social ukážou ve velkém okně seznam a detail vedle sebe. V úzkém okně je to jeden sloupec jako na iPhonu.

**Architecture:** Jeden společný kontejner `ListDetail` nad systémovým `NavigationSplitView`: detail má vlastní `NavigationStack` a sbalení řídí `preferredCompactColumn`. Zkouška na malé appce ukázala, že jen tahle podoba udrží při zúžení okna `@State` detailu i obrazovku otevřenou uvnitř něj.

**Tech Stack:** SwiftUI, iOS 27, XCTest.

**Spec:** docs/superpowers/specs/2026-12-26-ipad-interface-design.md

## Global Constraints
- O sloupcích rozhoduje šířka okna (`horizontalSizeClass`), systém je při zúžení sám složí.
- iPhone nechává dnešní `NavigationStack`, i na šířku. Velký iPhone na šířku má třídu `regular` a `NavigationSplitView` by ho rozdělil; přepsat mu třídu nejde (prázdná obrazovka).
- Bez nových závislostí. Komentáře a texty česky.
- `body` v `SocialHomeView` a `SocialChatView` nesmí narůst (na iPhonu je zásobník 1 MB).

## Review Focus
1. Přepnutí na jinou konverzaci nebo příspěvek s rozepsaným textem: text tam po návratu zůstane.
2. Otevřený příspěvek a v seznamu přepnutí na Přátele nebo obnova: detail nezmizí.
3. Smazání otevřeného zápasu, konverzace nebo příspěvku: vpravo zůstane prázdný stav, ne starý obsah.
4. Rozepsaný nový příspěvek a klepnutí do seznamu nebo na jinou záložku: nic se neztratí.
5. Druhá obrazovka v detailu (profil chatu, záznam hodů) a výběr jiného řádku: otevře se nový detail, ne stará podobrazovka.

### Task 1: Kontejner
**Files:** Create `Dartiqo/Design/ListDetail.swift`, Modify `Dartiqo/Design/WideLayout.swift`, Test `DartiqoTests/WideLayoutTests.swift`, `DartiqoTests/ListDetailTests.swift`

**Produces:**
- `WideLayout.listColumn(width: CGFloat) -> CGFloat` (340–400, detailu nechá aspoň 450, dokud to jde)
- `WideLayout.usesColumns: Bool` (iPad)
- `ListDetail(item: Binding<Item?>, list:, detail: (Item) -> , empty:)`, `Item: Hashable & Identifiable`
- `EnvironmentValues.besideList: Bool` (detail opravdu stojí vedle seznamu)
- `EnvironmentValues.unsentTexts: UnsentTexts?` a `View.keepsUnsent(_ key: String, text: Binding<String>, draft: String)`
- `View.hidesTabBarOnPhone()`, `View.detailWidth()` (nejvýš 700, jen vedle seznamu)
- [ ] Testy: na 744, 834, 1133, 1210 a 1376 bodech zbude na detail aspoň 400; okno s přepnutou třídou compact → regular → compact drží `@State` detailu i obrazovku v něm; smazaný výběr ukáže prázdný stav.
- [ ] Implementace, testy projdou, commit.

### Task 2: Moje hry
**Files:** Modify `StatsView.swift` (`HistoryView`, `RecentGamesCard`), `RootView.swift`
- [ ] Výběr je jedna hodnota `HistoryEntry` (`.match(UUID)`, `.training(UUID)`), vybraný řádek je označený.
- [ ] Smazaný otevřený záznam vyprázdní detail. „Všechny hry“ z Domů přepne v širokém okně na záložku Moje hry.
- [ ] Ověřit v simulátoru, commit.

### Task 3: Zprávy
**Files:** Modify `SocialMessagesView.swift`, `SocialChatView.swift`, `SocialChatInfo.swift`, `SocialGroupInfoView.swift`, `SocialHomeView.swift` (`SocialRootView.stack`)
- [ ] Seznam vlevo zůstává živý, otevřená konverzace je označená, lišta záložek vedle chatu nezmizí.
- [ ] Rozepsaná zpráva se drží podle hráče nebo skupiny.
- [ ] Ověřit s ukázkovými daty (`SocialMessagesPreviewData`), commit.

### Task 4: Social
**Files:** Modify `SocialHomeView.swift`, `SocialTagFeedView.swift`, `SocialCommentsView.swift`, `SocialFeedModel.swift`
- [ ] `enum SocialFeedDetail { post(String), notifications, myProfile, profile(SocialAuthor), tag(String) }`: feed vlevo, tohle vpravo. Z detailu se další obrazovky otevírají v detailu.
- [ ] Composer je na iPadu list přes obrazovku, na iPhonu dál samostatná stránka.
- [ ] Příspěvek, který seznam vyřadí, drží vedlejší `SocialFeedModel` a ověří ho na serveru.
- [ ] Ověřit, commit.

### Task 5: Závěrečné ověření
- [ ] iPad na šířku, na výšku, úzké okno, otočení s rozepsanou zprávou. iPhone: stejné snímky před a po.
- [ ] Celá sada testů (6 testů padá už na čistém základu, řeší je jiná session).
- [ ] `graphify update .`, sloučit do `main`.

### Úkol 6: Social bez sloupců
**Files:** Modify `SocialHomeView.swift`, `SocialMessagesView.swift`, `SocialChatView.swift`, `SocialTagFeedView.swift`, `SocialCommentsView.swift`, `SocialComposerView.swift`, `SocialFeedModel.swift`, `ListDetail.swift`, `SteadySheet.swift`, `WideLayout.swift`, Test `DartiqoTests/SocialWideWindowTests.swift`, `DartiqoTests/SteadySheetTests.swift`
- [x] Příspěvek, chat, profil, upozornění i nový příspěvek se otevírají přes seznam v běžném `NavigationStack`.
- [x] `View.readableWidth()`: na iPadu nejvýš 700 bodů uprostřed, na iPhonu beze změny.
- [x] `steadySheet`/`steadyCover` zůstávají: změna šířky okna přepne záložky a obyčejné `.sheet` přitom ztratí rozepsaný text i bez sloupců.
- [x] Z `ListDetail` zmizelo, co sloužilo jen Social (`keepsUnsent`, `hidesTabBarOnPhone`, `columnBarTop`, `detailWidth`).
- [x] Test: chat, komentář i nový příspěvek se otevřou přes seznam a rozepsaný text přežije změnu šířky.
