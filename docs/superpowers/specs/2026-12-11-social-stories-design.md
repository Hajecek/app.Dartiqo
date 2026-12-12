# Dartiqo Social: Stories (návrh)

Datum: 2026-12-11. Týká se dvou repozitářů:

- **App:** Dartiqo (SwiftUI), složka `Dartiqo/Features/Social` (nová podsložka `Stories/`), API klient `Dartiqo/Data/Online/SocialAPI.swift` (nebo nový `SocialStoriesAPI.swift` vedle).
- **Backend:** PHP, worktree `htdocs/dartiqo/.claude/worktrees/dartiqo-social`. Kód v `app/Social/*`, `app/Controllers/Api/SocialController.php` (nebo nový `SocialStoriesController.php`), routy v `routes/`, migrace v `database/social/migrations/0012_stories.sql`, databáze `dartiqo_social`.

Poznámky „(moje rozhodnutí)“ jsou věci, které uživatel přímo neurčil a rozhodl jsem je já. Lze je změnit.

## Záměr

Stejný cíl jako u typů příspěvků: **víc obsahu a víc důvodů otevírat Social** (moje rozhodnutí, uživatel to nepopřel). Stories jsou rychlé, dočasné a nemusí být dokonalé, takže snižují laťku pro sdílení. Uživatel chce plnohodnotný **builder Stories**: plnou úpravu textu a přidávání dalších prvků. Obsah builderu nechal na mně.

## Co určil uživatel

1. Stories jsou **nahoře ve feedu** v řadě.
2. Každá Story je **dočasná na 24 hodin** a pak **automaticky zmizí**.
3. **Kompletní úprava textu** a **přidávání různých věcí**, tedy builder.
4. Po odeslání se **vlastní Story ukáže v řadě** (jako první kroužek).
5. V řadě jsou **jen sledovaní** (a já).
6. Technická cesta **A: vrstvy** (pozadí + JSON vrstev, nativní vykreslení v přehrávači).

## Cíle

1. **Řada Stories** nad příspěvky ve feedu (jen záložka Social/feed, ne profil – moje rozhodnutí).
   - První kroužek „Tvoje Story“: bez aktivní Story s „+“ (otevře builder), s aktivní Story ji pustí; dlouhý stisk nebo malé „+“ přidá další.
   - Během nahrávání má vlastní kroužek prstenec průběhu; po chybě červený stav s „Zkusit znovu“.
   - Pak **jen lidé, které divák sleduje** (rozhodnutí uživatele; stejný okruh jako `circle()` ve feedu „Přátelé“), s aktivními Stories, které smí vidět. Řada nezávisí na přepínači feedu. Neviděné (barevný prstenec, `Theme.brand`) první, viděné (šedý prstenec) za nimi; uvnitř skupiny podle nejnovější Story.
   - Řada se načte spolu s feedem a obnoví se s ním (pull to refresh, návrat z pozadí).
2. **Přehrávač** (celoobrazovkový):
   - Proužky průběhu nahoře, jeden na Story autora; fotka/textová Story 5 s, video podle délky (max 15 s).
   - Klepnutí vpravo další, vlevo předchozí; na konci autora plynule na dalšího autora; tah dolů zavře; podržení pauza.
   - Hlavička: avatar, jméno, „před 3 h“; klepnutí otevře profil.
   - Spodní lišta pro cizí Story: rychlé reakce emoji (stejná sada jako u příspěvků). Autor dostane reakci do seznamu diváků.
   - Vlastní Story: dole „Viděno N“ (otevře seznam diváků s reakcemi) a menu se „Smazat“.
   - Zobrazení se zaznamená na serveru při prvním zobrazení každé Story.
3. **Builder** (celoobrazovkový, plátno 9:16):
   - **Pozadí**: fotka nebo video z galerie či z kamery (video max. 15 s, oříznutí na začátek, převod přes `SocialVideoTranscoder`), nebo barevný přechod (sada ~8 přechodů) pro textovou Story. Fotka jde posunout a přiblížit (výplň plátna).
   - **Text**: libovolně vrstev. Pro každou: 5 stylů písma, paleta barev, podklad (žádný / plný / průsvitný), zarovnání (vlevo/střed/vpravo), velikost. Úprava přímo na plátně s klávesnicí.
   - **Nálepky Dartiqo**:
     - *Zápas* – výběr ze zápasů jako v typu Zápas; ukazuje soupeře, výsledek, průměr, nejvyšší zavření, 180. Klepnutí v přehrávači otevře detail/kartu zápasu.
     - *Úspěch* – výběr jako v typu Úspěch.
     - *Osobní rekord* – vybraný rekord hráče (nejvyšší průměr, nejvyšší zavření, …) z existujících statistik.
     - *Zahraj si se mnou* – klepnutí divákem otevře profil autora (napojení na online lobby až s Hledáním soupeře, viz níže).
   - **Běžné nálepky**: @hráč (vyhledávání přes `searchUsers`, klepnutí otevře profil), #hashtag (klepnutí otevře `SocialTagFeedView`), lokalita (`SocialLocationPicker`), čas (aktuální hodina), emoji.
   - **Gesta** pro každou vrstvu: tažení, otáčení a zvětšení dvěma prsty, přitahování ke středu s vodítkem a haptikou, smazání přetažením do koše dole. Klepnutí na text ho otevře k úpravě; klepnutí na nálepku přepne její variantu (světlá/tmavá/průsvitná – moje rozhodnutí).
   - **Viditelnost**: všichni / přátelé (stejné hodnoty `SocialAudience` jako u příspěvků, bez „jen já“).
   - **Odeslání**: tlačítko „Sdílet“ zavře builder hned a nahrávání běží na pozadí (stejně jako dnešní composer).
4. **24h expirace hlídá server**:
   - `expires_at = created_at + 24 h`, nastaví server, klient ho nemůže ovlivnit.
   - Každý dotaz na Stories filtruje `expires_at > NOW()`; prošlá Story nejde přes API načíst ani k ní zapsat zobrazení/reakci.
   - Úklid: třída `SocialStoryCleaner` smaže prošlé řádky (zobrazení, reakce) a soubory médií. Volá ji skript `scripts/social-stories-cleanup.php` pro cron (návod do README backendu) a navíc ji spustí i načtení řady a vytvoření Story, nejvýš jednou za 10 minut (zámek/časová značka v DB). Soubory tak zmizí i bez cronu, nejpozději při první aktivitě v Social (moje rozhodnutí).
   - Přehrávač, který zrovna ukazuje Story těsně před koncem, ji dohraje; v řadě po návratu zmizí.
5. **Zpětná kompatibilita vrstev**: vrstvy mají `type` a `version`; appka neznámý typ vrstvy přeskočí, server ho odmítne při uložení (validuje jen známé).

## Mimo rozsah (teď)

- Kreslení prstem, hudba, filtry na fotku, GIFy.
- Odpovědi na Story textem (Zprávy ještě nejsou) – jen emoji reakce.
- Highlights / archiv Stories po 24 h (prošlá Story se maže úplně).
- Notifikace (nový systém notifikací v Social není).
- Více fotek v jedné Story – každá Story je jedno pozadí; víc Stories = víc proužků.
- Světlý režim a překlady (stejně jako u typů příspěvků: barvy z `Theme`, texty na jednom místě).
- Sdílení Story mimo appku (vypálený obrázek, varianta C) – lze doplnit později.

## Čemu se vyhnout

- Story, která po 24 h jde pořád načíst přes API nebo zůstane její soubor na disku napořád.
- Rozdíl mezi tím, co autor složil v builderu, a tím, co vidí divák (jiná pozice, velikost nebo zalomení textu na jiném displeji).
- Rozbití feedu: chyba v načtení Stories nesmí shodit feed; řada se pak jen skryje.
- Únik soukromí: Story „přátelé“ vidí jen přátelé; zablokovaní/soukromé profily stejně jako u příspěvků.
- Mock data. Všechno přes API a DB.
- Zasekaný přehrávač při pomalém síti: další Story se přednačítá.

## Výchozí stav (co existuje)

- Feed: `SocialHomeView` (posts začínají hned pod lištou, `Self.headerTop`), `SocialFeedModel` (reload, live tick po 5 s).
- Média: `SocialDraftMedia` (`photo`, `video(URL, durationMs, poster)`), `SocialVideoTranscoder`, multipart upload s průběhem (`SocialAPI.create`), backend `SocialMediaStorage` (fotky přes `SocialPhotoStorage` jako zmenšený JPEG, videa MP4/MOV do `storage/social/video`, poster zvlášť).
- Výběry pro nálepky: `SocialMatchForm`/picker zápasů, `SocialAchievementPicker`, `SocialMentionSuggestions`, `SocialLocationPicker`.
- Viditelnost a přátelé: `SocialAudience`, `SocialRepository::feed` s polem `friends`.
- Backend nemá cron ani plánovač; skripty v `scripts/` se spouštějí ručně.

## Přístupy

- **A) Vrstvy – zvoleno uživatelem.** Server uloží pozadí (médium nebo přechod) a JSON vrstev s normalizovanými souřadnicemi. Editor i přehrávač vykreslují stejný SwiftUI pohled. Nálepky zůstanou klikací, text ostrý, video se nepřerenderovává. Daň: přesná shoda editoru a přehrávače, starší appka musí přeskočit neznámé vrstvy.
- **B) Zploštění na zařízení** do jednoho obrázku/videa. Jednodušší přehrávač, ale nálepky nejsou klikací a skládání videa (AVFoundation) je pomalé. Zamítnuto.
- **C) A + vypálený náhled.** Zbytečná práce navíc, dokud není sdílení mimo appku. Odloženo.

## Model dat

### Vrstvy (JSON `layers`)

Plátno je logicky **1080 × 1920** bodů plátna (9:16). Plátno obrazovku vyplní (aspect fill): `k = max(šířka/1080, výška/1920)`, plátno je vystředěné a co přečnívá, ořízne obrazovka (na telefonech do stran, na dnešních iPhonech s poměrem ~19.5:9 ~9 % plátna z každé strany, vidět je asi 883 z 1080 bodů). Pozadí tak jde vždy od horního do dolního okraje, bez černých pruhů. Builder i přehrávač používají stejnou geometrii, takže autor a divák na stejném typu telefonu vidí totéž. Lišty builderu a přehrávače leží v safe area přes pozadí a pod horní a dolní lištou je jemný ztmavovací přechod (scrim) kvůli čitelnosti (rozhodnutí 11 fáze 3; nahrazuje dřívější letterbox).

**Jediný převodní vzorec (moje rozhodnutí):** `k = zobrazená šířka plátna / 1080`. Všechny rozměry vrstev jsou v bodech plátna a na obrazovku se násobí `k`: velikost písma, šířka zalomení textu, odsazení podkladu, základní velikost nálepek. `x`/`y` jsou podíly 0–1 (střed vrstvy) vůči šířce resp. výšce plátna. `scale` a `rotation` se aplikují až na takto převedenou vrstvu. Editor i přehrávač používají stejný pohled `StoryCanvas` s tímto vzorcem.

Každá vrstva:

```json
{
  "id": "uuid",
  "type": "text | mention | hashtag | location | time | emoji | match | achievement | record | playWithMe",
  "v": 1,
  "x": 0.5, "y": 0.4,          // střed, 0–1 vůči šířce / výšce plátna
  "scale": 1.0,                // 0.3–4
  "rotation": 0.0,             // radiány
  "z": 3,                      // pořadí
  "style": { ... },            // typově specifické vzhledové volby
  "data": { ... }              // typově specifický obsah
}
```

- `text`: `data.text` (max 500 znaků), `style.font` (jeden z 5 klíčů), `style.color` (hex z palety), `style.background` (`none|solid|translucent`), `style.align`, `style.size` (základní velikost v bodech plátna). Zalamování na pevnou šířku v bodech plátna, aby se řádky lámaly stejně všude.
- `mention`: `data.publicId`; jméno doplní server při čtení (aktuální username). Neexistující uživatel = vrstva se vynechá.
- `hashtag`: `data.tag` (stejná pravidla jako hashtagy v příspěvcích).
- `location`: `data` jako `SocialLocation`.
- `time`: `data.at` (ISO čas z builderu).
- `emoji`: `data.emoji` (jeden grafém).
- `match`: `data` = snapshot zápasu (`SocialMatchCard`) ve stejném tvaru a se stejnou validací jako typ Zápas (`MatchType::validate`). Picker je stejný jako u typu Zápas, takže nabízí i lokální zápasy.
- `achievement`: `data` = snapshot jako u typu Úspěch, validace přes `AchievementType` (kariérní úspěchy server dohledá, tréninkové a rekordy hlídá limity hodnot).
- `record`: `data` = rekord ve stejném tvaru jako „record“ úspěch v `AchievementType`, se stejnými limity hodnot; nabízí jen rekordy, které už typ Úspěch zná.
- (Moje rozhodnutí: nálepky Dartiqo validuje server **stejně jako odpovídající typy příspěvků**, ne přísněji. Dohledávání každé hodnoty ze serverových statistik by výrazně zvětšilo fázi 4 a nesedělo by s lokálními zápasy. Přísnější ověření lze doplnit později pro příspěvky i Stories najednou.)
- `playWithMe`: bez dat.

Limit: max 30 vrstev, max 10 nálepek Dartiqo (moje rozhodnutí).

### Tabulky (migrace `0012_stories.sql`)

- `social_stories`: `id`, `uuid` (idempotence uploadu jako u příspěvků), `author_id`, `background_kind` (`photo|video|gradient`), `media_path`, `poster_path`, `width`, `height`, `duration_ms`, `gradient` (klíč), `layers` (JSON), `audience` (`everyone|friends`), `created_at`, `expires_at` (index), `view_count`.
- `social_story_views`: PK (`story_id`, `viewer_id`), `viewed_at`, `reaction` (emoji, nullable).

### API (moje rozhodnutí, ve stylu dnešních rout)

- `GET  /api/v1/social/stories` – řada: já + sledovaní s aktivními Stories viditelnými pro diváka, každý se seznamem Stories (včetně vrstev, URL médií, `seen`). Pořadí: já, neviděné, viděné.
- `POST /api/v1/social/stories/{uuid}` – vytvoření (multipart: `background`, médium + poster, `layers` JSON, `audience`).
- `POST /api/v1/social/stories/{id}/view` – zobrazení (idempotentní).
- `POST /api/v1/social/stories/{id}/react` – emoji reakce (přepíše předchozí).
- `GET  /api/v1/social/stories/{id}/viewers` – jen autor; diváci s reakcemi.
- `POST /api/v1/social/stories/{id}/delete` – jen autor; smaže řádek i soubory hned.

Limit: max 30 aktivních Stories na autora (moje rozhodnutí); nad to `SocialQuotaExceeded`.

## Fáze

1. **Backend**: migrace, repository, ukládání médií, validace vrstev, API, expirace v dotazech, úklidový skript, testy v `tests/social/run.php`.
2. **Řada a přehrávač**: API klient, model řady, řada ve feedu, přehrávač se zobrazením, reakcemi, diváky a smazáním. Vykreslení vrstev (sdílený `StoryCanvas`) s textem a jednoduchými nálepkami.
3. **Builder – pozadí a text**: výběr/kamera, přechody, textové vrstvy s plnou úpravou, gesta, koš, odeslání na pozadí s průběhem v kroužku.
4. **Builder – nálepky**: @hráč, #hashtag, lokalita, čas, emoji, zápas, úspěch, rekord, Zahraj si se mnou; klikací v přehrávači.

## Ponecháno na stavitele

- Konkrétních 5 fontů, paleta barev a přechodů (z `Theme` a systémových fontů, bez nových licencí).
- Vzhled nálepek Dartiqo (v duchu existujících karet `SocialMatchCardView`, `SocialAchievementCard`).
- Přednačítání médií a cache v přehrávači.
- Rozdělení kódu do souborů v `Features/Social/Stories/`.
