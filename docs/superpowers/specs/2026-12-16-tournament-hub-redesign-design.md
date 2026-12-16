# Tournament Hub – redesign (varianta B)

## Proč
Hub je nepřehledný: před prvním turnajem je pět vrstev ovládání (3 ikony v liště, 6 záložek, hledání + filtr,
přepínač typu, banner Radaru) a všechno má stejnou váhu. Detail je mřížka devíti stejných tlačítek.
Cíl: na první pohled vidět, *co se kdy a kde hraje*, a vizuálně sedět k Domů (Dartiqo).

## Cíle / ne-cíle
- Cíl: méně ovládání nahoře, seznam podle času, detail s jasnou hlavní akcí (Jdu).
- Cíl: jazyk Domů – široké černé nadpisy, popisky verzálkami s prostrkáním, tmavé karty `white 0.085`
  r=24, řádky se šipkou `arrowtriangle.right.fill`, sklo (`glassEffect`), žlutá jen jako akcent.
- Ne-cíl: změny backendu a API (vše jde nad stávajícími endpointy).
- Anti-cíl: ztratit funkci – každá akce z dnešního detailu zůstane dostupná.

## Přístupy
- A) jen nový vzhled, 6 záložek zůstane – zamítnuto, nahoře zůstane přeplněno.
- **B) nová struktura + vzhled – zvoleno uživatelem.**

## Hub
```
TURNAJE                         🔍  📡  ＋
[  Turnaje  |  Mapa  |  Moje  ]          (skleněný segment)
[📍 Kdekoli ▾] [Vše·STEEL·SOFT ▾] [Filtry]   (jedna řada čipů)
TENTO VÍKEND ───────────────────────
┃ SO   Regional Pardubicko                ›
┃ 19.  STEEL · Vraclav · 11:00   👥 3
PŘÍŠTÍ TÝDEN ─────────────────────── …
LEDEN 2027 ───────────────────────── …
```
- Tři segmenty: **Turnaje** (seznam), **Mapa** (stávající mapa, nový vzhled ovládání), **Moje**.
- „Blízko“ = čip polohy (Kdekoli / V okolí 10–250 km, vyžádá polohu); typ šipek = čip; ostatní filtry v listu Filtry.
- Seznam: stránkovaný `search`, seskupený na klientu podle `startDate` (Dnes, Tento víkend, Tento týden,
  Příští týden, pak měsíce). Řádek: datum v dlaždici, barevný proužek typu (STEEL modrá, SOFT růžová, BOTH fialová,
  UNKNOWN šedá), název 2 řádky, meta řádek typ · město · čas/„Čas bude upřesněn“, vpravo vzdálenost, počet jdoucích, štítek NOVÉ / ZRUŠENO.
- Hledání: lupa v liště → `.searchable`; v prázdném hledání řádek „Zeptej se AI“ (Finder).
- Radar: ikona v liště (vyplněná, když je zapnutý); jedna nenápadná karta na konci seznamu, jen když vypnutý.
- `+` menu beze změny (sken, odkaz, ručně).
- **Moje**: sekce Uložené, Jdu / Mám zájem, Přidal jsem (stav kontroly), Spravuji. Prázdné stavy s výzvou.
- Kalendářová záložka a „Blízko“ jako samostatné obrazovky zanikají (nahrazeno seskupením a čipem polohy).

## Detail
```
‹                                  🔖  ⤴
╭ tmavá hero karta, záře barvy typu ─────╮
│ STEEL · REGIONAL CHAMPIONSHIP           │
│ Regional ČŠO dvojic a jednotlivců       │
│ SOBOTA 2. LEDNA · Čas bude upřesněn     │
│ Napajedla · Na Malině 1380              │
╰─────────────────────────────────────────╯
 (⤴ Navigovat) (📅 Kalendář) (✉ Pozvat) (🌐 Web)   kulatá tlačítka
 [ banner Zrušeno/Odloženo, pokud je ]
 PŘÁTELÉ  👤👤 Eva a 2 další jdou
 INFORMACE  řádky: Kdy · Kde · Prezence · Startovné · Formát · Kapacita · Kontakt
 O TURNAJI  text, pravidla
 Novinky pořadatele
 řádky › Komentáře (n) · Chat · Zdroje a historie změn · Pořadatel/Převzít správu
 Nahlásit chybu (text, dole)
━ spodní skleněná lišta: [ Jdu ✓ (žlutá) ] [ ☆ Mám zájem ] ━
```
- Registrace: řádek v Informacích + tlačítko, jen když existuje URL (žádná neaktivní tlačítka).
- Zdroje a historie změn → samostatná obrazovka (dnes inline).
- Plakát: náhled v hero kartě vpravo, klepnutí = celá obrazovka.

## Na builderovi
Přesné odstupy, animace, světlý režim (zachovat čitelnost: `Theme.accent` místo `brand` u textu),
VoiceOver popisky, název souborů. Testy: seskupení podle týdnů (čistá funkce) + stávající suite.
