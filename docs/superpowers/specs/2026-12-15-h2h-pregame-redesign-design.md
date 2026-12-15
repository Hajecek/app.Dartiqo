# Head-to-Head před zápasem — redesign

## Proč

Obrazovka, která naskočí po výběru soupeře (los, rozhoz, ruční výběr) a pak spustí hru, má působit jako velký moment před zápasem, ve vizuálním jazyce celé aplikace (žlutý gradient, plující záře, tečky, skleněné karty, nástup po pružině), a říct v číslech, jak si se soupeřem stojíš. Dnešní verze je čistě černá plocha (dvě poloviny se šikmým pruhem, resp. avatary + bilance + kolečka V/P) a nenese žádná čísla.

Odsouhlasený náhled: `.superpowers/brainstorm/…/content/statistiky-v3.html`, varianta 1.

## Cíle

- Celá obrazovka v barvách: žlutá nahoře přechází přes jantarovou do černé (stejné barevné zastávky jako `HomeHeroBackground`, roztažené na výšku obrazovky), přes ni dvě plující záře.
- Tečky (`HomeDots`) **jen nahoře za hráči**, maskované elipsou, do stran a dolů mizí. Pod statistikami nejsou.
- Barvy s jedním významem všude: **ty = `Theme.brand` (žlutá), soupeř = bílá, prohra = červená (`h2hLoss`)**. V každém řádku srovnání je lepší hodnota plná, horší ztlumená (~0.42).
- Animace: rozlití barvy shora → hráči přijedou zboku → skóre „pop“ → karty vyjedou zdola → pruhy rostou od středu → graf se nakreslí zleva doprava (trim), pak se dobarví plocha a naskočí koncové štítky a kolečka V/P. `reduceMotion` = vše hned bez pohybu.
- Tlačítko „Začít hru“ a ✕ beze změny chování; automatické plnění **6 s** (dřív 3,5 s), u `reduceMotion` zůstává krátké.

## Nečíle

- Head-to-Head hub v profilu a detail soupeře (`HeadToHeadListView`, `HeadToHeadStandingView`) se nemění.
- Úvod ranked zápasu (`RankedSearchView`) se nemění.
- Volající v `SetupView` se nemění — veřejné rozhraní `HeadToHeadPregameView` zůstává.

## Anti-cíle

- Nevymýšlet čísla, která nemáme (statistiky přítele, který s tebou ještě nehrál).
- Ne „plakát odjinud“ — žádné cizí fonty ani styly mimo aplikaci.

## Rozvržení (shora)

1. Kapitálkový řádek: `HEAD-TO-HEAD · <režim> · N ZÁPASŮ`, u prvního zápasu `✦ PREMIÉRA · <režim>`.
2. Hráči: avatar ty (žlutý prstenec) – skóre `5:3` černě na žluté – avatar soupeř (bílý prstenec); jména pod avatary; pod skóre černá kapsle `↑ VEDEŠ` / `↓ PROHRÁVÁŠ` / `VYROVNÁNO`, u prvního zápasu `0:0` a kapsle `PRVNÍ VZÁJEMNÝ ZÁPAS`. Bot má štítek `Lv.N`, ghost a bot své portréty jako dnes.
3. **Karta „souboj v číslech“** (tmavé sklo):
   - Vzájemné zápasy: nahoře úspěšnost `63 % … 37 %` s rozděleným pruhem; pod tím řádky ty | název + pruhy od středu ven | soupeř: **Průměr, Prvních 9, Checkout, 180** (jen řádky, pro které existují data).
   - První zápas: hlavička `TVOJE FORMA … <SOUPEŘ>`; řádky Průměr, Checkout, 180/leg. U bota z `BotLevel` (cílový průměr, checkout, 180/leg); u přítele/ghostu bez dat pomlčka a neutrální pruh.
4. **Karta s grafem**:
   - Vzájemné zápasy, X01: průměr v každém vzájemném zápase, dvě hladké křivky (ty žlutě s plochou, soupeř bíle), koncové štítky s posledním průměrem, pod každým bodem kolečko V/P/R.
   - Vzájemné zápasy bez X01: vývoj bilance (`formPoints`) — dvě schodovité křivky stejných barev.
   - První zápas: tvůj průměr v posledních 10 X01 zápasech (hladká křivka), u bota bílá čárkovaná čára jeho cílového průměru se štítkem a věta „Na <jméno> ti chybí X bodu“ / „Jsi nad jeho úrovní“. Bez tvých X01 zápasů karta s grafem není.
5. Spodní lišta jako dnes.

## Přístupy

- **Vlastní `Path` graf (zvoleno).** Hladká křivka (Catmull-Rom → kubické Bézierky), `trim(from:to:)` pro kreslení zleva doprava, plocha pod křivkou jako gradient. Plná kontrola nad animací, která je jádrem návrhu.
- Swift Charts (zamítnuto): aplikace je používá, ale neumí kreslit čáru postupně; jen růst od nuly / prolnutí.

## Data a struktura

- Nový čistý typ v `Core/Game` (např. `H2HPregameStats`), testovatelný bez UI:
  - z `HeadToHead.side(me:mine:)` pro obě strany (průměr, prvních 9, checkout %, 180, legy),
  - nová funkce: průměr obou stran **po jednotlivých zápasech** (chronologicky) + výsledek,
  - pro první zápas: tvých posledních 10 X01 průměrů ze `store.matches` a srovnávací hodnoty bota z `BotLevel`.
- View: přepis `HeadToHeadPregameView` v `HeadToHeadView.swift`, rozdělený na menší podpohledy (pozadí, hlavička, karta srovnání, graf). Starý `debutLayout`/`rivalryLayout` a `debutReveal` zmizí.
- Testy: nový typ statistik (zápas po zápasu, chybějící X01, bot, přítel bez dat).

## Na stavitele

- Přesné velikosti a rozestupy, aby se vše vešlo na nejmenší iPhone bez scrollu (při nedostatku místa nejdřív ubrat řádek „Prvních 9“).
- Accessibility label: shrnutí bilance a klíčových čísel jednou větou.
