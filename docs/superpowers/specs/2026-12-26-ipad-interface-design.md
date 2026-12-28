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
- Po zapsání součtu zůstává číselník na místě i v pauze před dalším hráčem, jen nebere doteky. Na šířku i na výšku; na telefonu ustoupí jako dřív.

**Zprávy a Social:** nedělí se na sloupce. Feed, seznam zpráv i chat jdou přes celé okno a příspěvek nebo konverzace se otevřou jako další obrazovka, stejně jako na iPhonu. Karty a text drží na iPadu uprostřed šířku nejvýš 700 bodů. (Rozhodnutí uživatele 27. 12. po vyzkoušení rozdělené podoby.)

**Fantasy, Kariéra a Turnaje:** uživatel 27. 12. vybral z nákresů „všude A“.

Varianty: Fantasy A velká sestava a vedle přehled (vybraná), B tři stejné sloupce. Kariéra A velký zápas a vedle žebříčky (vybraná), B úzký sloupec s hráčem vlevo. Turnaje A karty po dvou vedle sebe (vybraná), B seznam vedle mapy.

- Společná hranice: vedle sebe od 860 bodů šířky, když je okno dost vysoké. Pod ní (iPad 11" na výšku, Split View) stojí karty pod sebou, nejvýš 700 bodů široké.
- Fantasy, Tým: žlutý pruh přes celé okno, jeho obsah drží hrany karet pod ním. Vlevo velká sestava na terči, vpravo karty Rozpočet, Kolo a Karty. Na výšku jsou Kolo a Karty pod sestavou.
- Fantasy, Klub: pruh přes celé okno. Kolo: výběr kola jede přes celé okno. Přestupy: hledání běžně široké. Zakládání klubu: obsah i tlačítko nejvýš 560 bodů.
- Kariéra, Přehled: nahoře nízký pruh (hráč, datum, peníze a pořadí), pod ním vlevo velký zápas a program, vpravo žebříčky, obhajoba a hráč. Tlačítko Hrát je vidět hned po otevření, lišta s časem ho nezakrývá.
- Kariéra, ostatní obrazovky: seznamy a karty nejvýš 700 bodů uprostřed, barevné pozadí přes celé okno. Pavouk zůstává přes celé okno.
- Turnaje: karty po dvou v řádku podle času, každá se svým datem, karty v řádku jsou stejně vysoké. Přepínač Turnaje, Mapa, Moje má nejvýš 420 bodů a stojí uprostřed. Mapa zůstává samostatná přes celé okno. Detail turnaje i spodní tlačítka nejvýš 700 bodů.
- Okna otevřená ze záložek (nová liga, nová kariéra, přidání turnaje, výběr hráče) přežijí změnu velikosti i s rozepsaným textem (`steadySheet`). Co na ně navazuje, se otevře až po jejich zavření.
- Fantasy: tlačítka lišty stojí ve stejném řádku jako záložky, i když se s novou záložkou mění barvy lišty (`barsInOneRow`).
- Fotka v detailu hráče drží na iPadu poměr jako na telefonu, po stranách se ztrácí do barvy pozice.
- iPhone beze změny.

**Trénink, Ranked, Online, Profil a Nastavení:** uživatel 28. 12. vybral z nákresů.

Varianty: Trénink A pruh se sérií nahoře, B přehled vlevo a hry vpravo (vybraná). Ranked A velká liga a vedle žebříček se zápasy (vybraná), B všechno pod sebou. Online A založení a kód vlevo, lobby vpravo (vybraná), B lobby přes celou šířku. Profil A hráč vlevo, B avatar nahoře a karty po dvou (vybraná). Nastavení A seznam vlevo a otevřená položka vpravo (vybraná), B skupiny po dvou.

- Trénink: nadpis přes celou šířku, vlevo Série a Doporučeno, vpravo hry s většími dlaždicemi, na iPadu 11" na šířku po třech.
- Nastavení tréninku: tlačítko Hrát drží šířku karet nad ním.
- Trénink u terče: stejné rozvržení jako zápas. Na šířku velký cíl, šipky a stav vlevo, zápis a spodní lišta vpravo. Na výšku jeden sloupec s většími číslicemi a tlačítky. Vedle a Trefa sahají až ke spodní liště, číselník po zapsání součtu na šířku zůstává na místě (na výšku ho vystřídá karta „Součet zapsán“). Výsledek zůstává v jednom sloupci.
- Ranked: vlevo velká karta ligy a v ní tlačítko Hledat soupeře, vpravo Žebříček a pod ním Poslední zápasy. V užším okně zůstává tlačítko v dolní liště.
- Online: vlevo Vytvořit zápas, Mám kód, moje lobby a pozvánky, vpravo otevřená lobby. Spodní lišta se v širokém okně neukazuje, její tlačítka jsou v kartách.
- Profil: od 700 bodů šířky karty po dvou, v řadě stejně vysoké: Statistiky a Kamarádi, Vzájemné zápasy a vedle Moments, Milníky a Nastavení.
- Nastavení: od 700 bodů šířky vlevo skupiny, vpravo vybraná skupina. Položka (kalibrace, komentátor, pravidla) se otevře taky vpravo. Po zúžení okna zůstane otevřená a zabere celé okno, Zpět vede na seznam. Kamera pro kalibraci jde vždycky přes celé okno. Záře Social se vedle seznamu nekreslí, na jeho hraně by se uřízla.
- Přihlašovací okno ukáže na šířku celý obsah i s řádkem „Už máš účet?“. Kamarádi, vzájemné zápasy, milníky a další seznamy nejvýš 700 bodů uprostřed.
- iPhone beze změny.

**Pořadí**
1. Navigace, Domů, příprava hry, zápas a zamrznutí po otočení.
2. Moje hry (seznam a detail vedle sebe), Zprávy a Social (viz níž).
3. Fantasy, Kariéra a Turnaje (viz výš).
4. Trénink, Ranked, Online, Profil, Nastavení a zbylé seznamy (viz výš).

**Mimo první část:** detail zápasu, Social, vnitřek modulů, zkratky na klávesnici.

**Zamrznutí:** 26. 12. jednou, po otočení na šířku a otevření přípravy hry. Hlavní vlákno stálo ve stavbě stromu přístupnosti (`AccessibilityViewGraph`). Na aktuálním kódu se čtyřikrát nezopakovalo. Bez známé příčiny se neopravuje, cesta se po přestavbě znovu zatíží.
