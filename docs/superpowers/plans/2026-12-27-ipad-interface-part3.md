# iPad rozhraní, část 3

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Rozložení vybral uživatel („všude A“), plán se provádí rovnou v této session.

**Goal:** Fantasy, Kariéra a Turnaje využijí velké okno iPadu podle vybraných nákresů.

**Architecture:** Jedno rozvržení `MainAside`: v širokém okně velká část vlevo a sloupec karet vpravo, jinak všechno pod sebou v pořadí z kódu. Jsou to pořád tytéž pohledy, takže změna okna nic nezavře ani nenačte znovu. Turnaje používají stejnou hranici pro karty po dvou.

**Tech Stack:** SwiftUI, iOS 27, XCTest.

**Spec:** docs/superpowers/specs/2026-12-26-ipad-interface-design.md

## Global Constraints
- O rozložení rozhoduje velikost okna: vedle sebe od 860 bodů šířky a 560 výšky.
- iPhone beze změny, i na šířku. Na iPhonu se nesmí prohloubit strom pohledů (zásobník 1 MB).
- Bez nových závislostí. Komentáře a texty česky.

## Review Focus
1. Změna šířky okna s otevřeným detailem turnaje, profilem nebo oknem výběru hráče: nic se nezavře.
2. Přetažení hráče na jinou pozici ve velké sestavě: dopadne na správné místo.
3. Lichý počet turnajů ve skupině a dlouhé názvy: karty v řádku jsou stejně vysoké, poslední se neroztáhne.
4. Kariéra bez zápasu, bez žebříčků nebo bez obhajoby: nevznikne prázdný sloupec.
5. Fantasy bez otevřeného kola a bez historie: pravý sloupec nemá prázdné karty.

### Task 1: Společné rozvržení
**Files:** Modify `Dartiqo/Design/WideLayout.swift`, Create `Dartiqo/Design/MainAside.swift`, Test `DartiqoTests/WideLayoutTests.swift`, `DartiqoTests/MainAsideTests.swift`

**Produces:**
- `WideLayout.hasAside(width: CGFloat, tall: Bool) -> Bool`
- `MainAside(wide: Bool, gap:, spacing:)`, `MainAside.columns(width:) -> (main, aside)`, `View.aside()`
- `View.tracksAside(_ wide: Binding<Bool>)`, `WideLayout.lastAside`
- `View.readableList()` pro `List` (okraje obsahu, posouvat jde celou plochou)
- [x] Testy: 402, 700, 834 a 956×390 pod sebou; 1032, 1133, 1210 a 1376 vedle sebe; pravý sloupec 320 až 420 a hlavní část vždy širší. Bez karet vpravo je hlavní část uprostřed.
- [x] Implementace, testy projdou, commit.

### Task 2: Fantasy
**Files:** Modify `FantasyTeamTab.swift`, `FantasyTacticalViews.swift`, `FantasyClubViews.swift`, `FantasyMarketViews.swift`, `FantasyTransferViews.swift`, `FantasyHomeView.swift`, Create `FantasyTeamAside.swift`
- [x] Pruh přes celé okno v Týmu a Klubu, velká sestava s většími hráči, karty Rozpočet, Kolo a Karty.
- [x] Kolo, Přestupy a zakládání klubu podle návrhu. Ověřit v simulátoru, commit.

### Task 3: Kariéra
**Files:** Modify `CareerOverviewView.swift`, `CareerNextMatchCard.swift`, `CareerCalendarView.swift`, `CareerRankingsView.swift`, `CareerMoneyView.swift`, `CareerProfileView.swift`, `CareerTournamentView.swift`, `CareerPlayerView.swift`
- [x] Nízký pruh, velký zápas, pravý sloupec. Ostatní obrazovky v čitelné šířce. Ověřit v simulátoru, commit.

### Task 4: Turnaje
**Files:** Modify `TournamentHubView.swift`, `TournamentCards.swift`, `TournamentDetailView.swift`, Test `DartiqoTests/TournamentHubTests.swift`
- [x] `TournamentGroupCard(columns:)`, karty po dvou s vlastním datem, přepínač uprostřed, detail v čitelné šířce. Ověřit, commit.

### Task 5: Závěrečné ověření
- [x] iPad na šířku, na výšku, změna velikosti okna s otevřenými obrazovkami; iPhone na výšku i na šířku beze změny; zásobník.
- [x] Celá sada testů, `graphify update .`, sloučení do `main`.
