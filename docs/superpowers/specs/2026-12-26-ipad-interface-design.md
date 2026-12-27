# iPad rozhraní

**Proč:** na iPadu běží Dartiqo jako roztažený iPhone. Jeden sloupec uprostřed, prázdné okraje, tlačítka přes celý displej a skóre, které od čáry nepřečteš.

**Varianty**
- A (vybraná): jedna aplikace, rozložení podle velikosti okna, systémová navigace s postranním panelem.
- B: samostatné iPad obrazovky nebo aplikace. Všechno by se udržovalo dvakrát.
- C: jen rozšířit sloupce. Displej by to nevyužilo.

**Zásady**
- Rozhoduje velikost okna, ne typ zařízení. Platí na výšku, na šířku, ve Split View i v oknech.
- iPhone zůstane beze změny, i na šířku.
- Změna velikosti okna nesmí zahodit rozdělanou práci (rozehraný zápas, vybranou záložku, běžící kameru).

**Navigace:** systémová lišta nahoře, která se dá rozbalit do postranního panelu. V panelu je navíc sekce Hrát: Ranked, Online, Kariéra, Turnaje, Fantasy. V úzkém okně se lišta vrátí dolů jako na iPhonu.

**Domů:** rozhodnutí uživatele 27. 12.: tři stejné sloupce se mu nelíbily, vybral „A – velké Hrát“.

Varianty: A velká karta Hrát lokálně a kolem ní zbytek (vybraná), B osobní přehled vlevo a hry vpravo, C pásy s nadpisy pod sebou.

- Od 1080 bodů šířky, shora dolů:
  1. pozdrav s datem vlevo, průměr s křivkou vpravo, v jednom řádku
  2. Hrát lokálně přes dvě třetiny, vedle pod sebou Ranked a Online
  3. rozehraná kariéra přes celou šířku, jen když nějaká je
  4. čtyři stejné dlaždice: Trénink, Kariéra, Turnaje, Fantasy
  5. aktivita, výzva nad sérií, poslední hry
- Od 700 bodů šířky (iPad na výšku) totéž ve dvou polovinách: Hrát lokálně přes celou šířku, Ranked vedle Online, dlaždice 2 × 2, dole aktivita s výzvou a sérií vedle posledních her.
- Karty v řadě začínají i končí stejně. Hrát lokálně dostane výšku, která zbude, ať se na iPad 11" vejde všechno bez posouvání.
- Pod 700 bodů a na iPhonu zůstává dnešní jeden sloupec beze změny.
- Změna velikosti okna nesmí zavřít otevřenou obrazovku, proto jsou to pořád tytéž karty v jednom rozvržení (`HomeBoard`).

**Příprava hry:** obsah i spodní tlačítka drží stejnou šířku. Hry vedle sebe ve čtyřech, když je místo. Sestava vlevo a přidání hráčů vpravo, začátek vlevo a shrnutí vpravo. Ve výběru bota je posuvník úrovně vidět hned.

**Zápas:** iPad stojí na stojanu u terče.
- Na šířku: skóre, šipky a stav legu vlevo, zápis a spodní lišta vpravo. Panely hráčů jsou pod sebou a číslice co největší.
- Na výšku: jeden sloupec, větší číslice a vyšší tlačítka.
- Dotykový terč a obraz kamery využijí celý pravý sloupec.

**Zprávy a Social:** nedělí se na sloupce. Feed, seznam zpráv i chat jdou přes celé okno a příspěvek nebo konverzace se otevřou jako další obrazovka, stejně jako na iPhonu. Karty a text drží na iPadu uprostřed šířku nejvýš 700 bodů. (Rozhodnutí uživatele 27. 12. po vyzkoušení rozdělené podoby.)

**Pořadí**
1. Navigace, Domů, příprava hry, zápas a zamrznutí po otočení.
2. Moje hry (seznam a detail vedle sebe), Zprávy a Social (viz níž).
3. Fantasy, Kariéra, Turnaje a zbytek.

**Mimo první část:** detail zápasu, Social, vnitřek modulů, zkratky na klávesnici.

**Zamrznutí:** 26. 12. jednou, po otočení na šířku a otevření přípravy hry. Hlavní vlákno stálo ve stavbě stromu přístupnosti (`AccessibilityViewGraph`). Na aktuálním kódu se čtyřikrát nezopakovalo. Bez známé příčiny se neopravuje, cesta se po přestavbě znovu zatíží.
