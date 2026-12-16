# Tournament Hub redesign – plán

**Cíl:** Hub se třemi segmenty (Turnaje · Mapa · Moje) a nový detail podle specu.
**Spec:** `docs/superpowers/specs/2026-12-16-tournament-hub-redesign-design.md`
**Provedení:** nativně v session (uživatel: „stav“).

## Globální omezení
- Jen SwiftUI v `Dartiqo/Features/Tournaments/`, bez změn API.
- Text v akcentu přes `Theme.accent` (světlý režim), výplně `Theme.accentFill`.
- Žádné neaktivní tlačítko: akce bez dat se neukazuje.

## Review focus
- Turnaj bez data → skupina „Termín bude upřesněn“ na konci.
- Vícedenní turnaj, který už začal → „Dnes“.
- Stránkování: další stránka se zařadí do existujících skupin (žádné dvojité nadpisy).
- Okruh bez povolené polohy → vyžádat polohu, do té doby se okruh neposílá.
- Zrušený turnaj → v detailu nejde dát „Jdu“, v řádku štítek ZRUŠENO.

### Úkol 1: `TournamentTimeline.groups(_:now:)` (TournamentCards.swift)
- Test `TournamentHubTests.timelineGroups`: dnes = st 16. 12. 2026 → klíče
  Dnes (16. 12. i probíhající 15.–17. 12.), Tento týden (čt 17.), Tento víkend (so 19.), Příští týden (út 22.),
  „Leden 2027“, „Termín bude upřesněn“ (bez data); stránkovaný vstup [A(19.), B(9. 1.)] + [C(19.)] → 3 skupiny.
- `static func groups(_ items: [Tournament], now: Date) -> [TournamentTimeline.Group]`, `Group { id, title, items }`.

### Úkol 2: Hub (TournamentHubView.swift)
- Hlavička TURNAJE + segment; `TournamentHubModel.Tab` = `.list, .map, .mine`.
- `TournamentFeed` (čipy poloha/typ/filtry, hledání z lupy, „Zeptej se AI“, skupiny, Radar karta).
- `TournamentMineTab` (Uložené, Jdu/Zájem, Spravuji, Přidal jsem).
- Smazat Kalendář, Blízko, Uložené, Objevit, `TournamentTile`.

### Úkol 3: Nový řádek a čipy (TournamentCards.swift), mapa s čipy (TournamentMapView.swift)

### Úkol 4: Detail (TournamentDetailView.swift) + `TournamentSourcesView`

### Úkol 5: Build, testy, simulátor, graphify, commit, merge do main
