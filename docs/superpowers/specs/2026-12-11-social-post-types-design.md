# Dartiqo Social: typy příspěvků (návrh)

Datum: 2026-12-11. Týká se dvou repozitářů:

- **App:** Dartiqo (SwiftUI), složka `Dartiqo/Features/Social`, API klient `Dartiqo/Data/Online/SocialAPI.swift`.
- **Backend:** PHP, worktree `htdocs/dartiqo/.claude/worktrees/dartiqo-social`.
  - Kód je v `app/Social/*` a `app/Controllers/Api/SocialController.php`.
  - Migrace jsou v `database/social/migrations/NNNN_*.sql`.
  - Databáze je `dartiqo_social`.

Poznámky „(moje rozhodnutí)“ jsou věci, které uživatel přímo neurčil a rozhodl jsem je já. Lze je změnit.

## Záměr

Cílem je **víc obsahu ve feedu**. Hráči mají mít víc důvodů něco zveřejnit a ostatní víc důvodů na to reagovat. Nejvíc pomáhá obsah, který vznikne jedním klepnutím (zápas, úspěch), a obsah, na který se reaguje (hlasování, kvíz).

Přibude osm typů příspěvků, které se vybírají ze spodního panelu. Každý typ má vlastní formulář, datový model a kartu ve feedu. Další typy musí jít přidat snadno.

## Cíle

1. Modulární systém `post_type`. Nový typ znamená:
   - na serveru jeden validátor a jeden presenter,
   - v appce jeden popis typu s ikonou, barvou, názvem, popisem, formulářem a kartou.
2. Osm typů:
   - Standardní příspěvek,
   - Anketa,
   - This or That,
   - Kvíz,
   - Výzva,
   - Sdílení zápasu,
   - Sdílení úspěchu,
   - Hledání soupeře.
3. Společné funkce:
   - viditelnost (už existuje),
   - komentáře zapnout nebo vypnout (už existuje),
   - označení hráčů přes @,
   - hashtagy,
   - lokalita,
   - koncept,
   - náhled před zveřejněním,
   - úprava,
   - smazání (už existuje).
4. Hlasování hlídá server: jeden hlas na hráče, výsledky počítá server, správnou odpověď kvízu klient dostane až po svém hlasu.
5. Zpětná kompatibilita:
   - staré příspěvky se zobrazují dál,
   - starší verze appky nespadne na neznámém typu.
6. Pro každý typ a formulář jsou stavy načítání, prázdný stav, chyba a úspěch. Interakce mají haptickou odezvu a přechody mezi formuláři jsou plynulé.

## Mimo rozsah (teď)

- **Světlý režim a překlady.** Uživatel je odložil na později jako samostatný krok pro celou appku. Nový kód ale:
  - bere barvy z `Theme` a sémantických barev, ne natvrdo `.black`/`.white`, kde to jde bez přestavby okolí,
  - má texty na jednom místě u každého typu (žádné rozházené řetězce), aby šly později převést do String Catalogu.
- **Zprávy.** Záložka Zprávy je zatím „Brzy“. Hledání soupeře se zatím propojí přes online lobby a profil, ne přes chat.
- **Notifikace.** Upozornění na označení, přijetí výzvy a podobně zatím nejsou, protože systém notifikací v Social není.

## Čemu se vyhnout

- Hlasy nebo výsledky, které jde zmanipulovat z klienta (dvojí hlas, podvržené počty, správná odpověď kvízu čitelná z odpovědi API).
- Mock data ve výsledku. Všechno jde přes API a DB.
- Rozbití feedu ve starší verzi appky. Dnes `SocialPostKind` dekóduje jen známé hodnoty a jeden neznámý typ by shodil dekódování celé stránky feedu.
- Ztráta nebo změna dnešních příspěvků a anket.

## Výchozí stav (co existuje)

**Tabulka `social_posts`:**
- `kind` ENUM(text, moment, photo, match, poll),
- `body`,
- `moment_snapshot` a `match_snapshot` (JSON),
- `photo_path` a rozměry fotky (jedna fotka),
- `audience` (everyone, friends, me),
- `comment_policy` (everyone, friends, off),
- počítadla.

**Ankety:**
- tabulky `social_polls` (multiple, anonymous, changeable, closes_at, voter_count), `social_poll_options` (label, vote_count) a `social_poll_votes` (PK option_id+user_id),
- hlasuje se přes `POST /social/posts/{id}/vote`.

**Karta zápasu:** `SocialMatchCard` už nese průměr, nejvyšší zavření, počet 180, úspěšnost zavírání (checkoutHits/Darts), první devítku a legy.

**Zápasy na serveru:** appka je nahrává přes `POST /api/v1/matches/{uuid}`, takže jsou v hlavní DB. Server tedy může ověřit, že zápas patří hráči.

**Úspěchy a rekordy:**
- tréninkové achievementy jsou lokálně (`AchievementUnlock`),
- kariérní jsou na serveru (`CareerAchievement`, `CareerAPI.achievements()`),
- osobní rekordy se počítají lokálně v `PlayerStatsView` (sekce Rekordy).

**Online hra:** existují online zápasy a lobby (`/api/v1/online-matches`, `/api/v1/online-lobbies`).

**Composer:** `SocialComposerView` umí jednu přílohu (fotka, Moment, zápas nebo anketa), viditelnost, komentáře a idempotentní `postID`. `SocialPollBuilder` je průvodce anketou.

## Zvolený přístup: B (obsah v JSONu, hlasování a účast ve sdílených tabulkách)

Uživatel vybral B.

### Zvažované přístupy

- **A, každý typ vlastní tabulky:**
  - Výhoda: databáze hlídá tvar dat.
  - Nevýhoda: každý typ znamená novou migraci, dotazy a API.
  - Hlasování by bylo třikrát skoro stejně.
- **B, kombinace (vybráno):**
  - Neměnný obsah typu je v `social_posts.payload` (JSON).
  - Hlasování (Anketa, This or That, Kvíz) má jeden společný základ, rozšířené dnešní tabulky anket.
  - Vlastní tabulky mají jen věci, kde se počítá nebo hlídá účast: účastníci výzvy a odpovědi na hledání soupeře.
- **C, všechno v JSONu včetně hlasů:**
  - Je nejjednodušší, ale nedá se spolehlivě zabránit dvojímu hlasu a manipulaci.
  - Zamítnuto.

## Návrh

### 1. Databáze (migrace `0007_post_types.sql` a další)

**`social_posts`:**
- `kind` se změní z ENUM na `VARCHAR(24) NOT NULL`. Platné hodnoty hlídá registr typů na serveru.
- Přibude `payload JSON NULL`: neměnný obsah typu, validovaný na serveru.
- Přibude `edited_at DATETIME NULL`: kdy byl příspěvek naposledy upraven.
- Přibude `location_name VARCHAR(120) NULL`.
- Přibudou `location_lat DECIMAL(9,6) NULL` a `location_lng DECIMAL(9,6) NULL`, které jsou volitelné.
- Stávající sloupce zůstanou (`photo_path`, `match_snapshot`, `moment_snapshot`).
  - Staré příspěvky se nepřevádějí.
  - Sdílení zápasu dál ukládá `match_snapshot`, aby fungovaly stávající karty i statistiky (moje rozhodnutí).

**`social_post_media`:**
- Sloupce: `id`, `post_id`, `position`, `type` ENUM(photo, video), `path`, `thumb_path`, `width`, `height`, `duration_ms`.
- Fotky a videa ve standardním příspěvku a fotky u This or That.
- Standardní příspěvek má max. 10 položek (moje rozhodnutí).
- Staré příspěvky s `photo_path` presenter vrací jako jednu položku média, takže klient vidí jednotný seznam.

**`social_post_mentions`:**
- Sloupce: `post_id`, `user_id`, PK obou.
- Vzniká z @handle v textu, server ověří, že hráč existuje.

**`social_post_tags`:**
- Sloupce: `post_id`, `tag` VARCHAR(40) (malými písmeny, bez #), PK obou, index `(tag, post_id)`.
- Server hashtagy parsuje z textu, klient je neposílá.

**Hlasování (rozšíření tabulek anket, bez přejmenování, aby zůstala data):**
- `social_polls`:
  - přibude `mode` ENUM(poll, this_or_that, quiz) DEFAULT poll,
  - přibude `correct_option_id BIGINT NULL`,
  - přibude `explanation VARCHAR(280) NULL`,
  - `closes_at` bude NULL (kvíz a This or That nemusí končit).
- `social_poll_options`: přibude `media_id NULL` (fotka možnosti u This or That), FK na `social_post_media`.
- `social_poll_votes` zůstane. PK (option_id, user_id) a kontrola v transakci brání dvojímu hlasu.

**Výzvy:**
- `social_challenges`: `post_id` PK, `discipline`, `format` ENUM(leaderboard, goal), `goal_value` (NULL u žebříčku), `starts_at`, `ends_at`, `participant_count`, `completed_count`.
- `social_challenge_entries`: `post_id`, `user_id`, `joined_at`, `value`, `best_match_uuid`, `completed_at` (NULL, dokud cíl nesplní), `updated_at`, PK (post_id, user_id).
- `social_challenge_matches`: `post_id`, `user_id`, `match_uuid`, PK všech tří. Jeden zápas se do výzvy započítá jen jednou.

**Hledání soupeře:**
- `social_opponent_responses`: `post_id`, `user_id`, `status` ENUM(offered, accepted, declined, withdrawn), `created_at`, PK (post_id, user_id).
- Stav samotné nabídky (otevřená nebo domluvená) je v `payload.status`. Mění ho jen server.

### 2. Server: registr typů

**Rozhraní `SocialPostType`** (PHP), jedna třída na typ v `app/Social/Types/`:
- `kind(): string`,
- `validate(array $input): array`: vrátí normalizovaná data nebo vyhodí chybu s českou zprávou,
- `store(PDO, int $postId, array $data): void`: uloží payload a případné pomocné tabulky,
- `present(array $row, Context $ctx): array`: vrátí část odpovědi pro daný typ,
- `editable(): array`: která pole jde po zveřejnění upravit.

**`SocialPostTypes`:** registr `kind => třída`.
- `SocialPayload::post` a `SocialService::create/presentPost` místo dnešních `if ($kind === ...)` volají registr.
- Dnešní typy (text, photo, moment, match, poll) se přepíšou do registru beze změny chování.

**Kompatibilita se starší appkou:**
- Nová appka posílá hlavičku `X-Social-Kinds: text,photo,...` se seznamem typů, kterým rozumí.
- Server pošle příspěvek neznámého typu jako `kind: "text"` s tělem „Tenhle příspěvek potřebuje novější Dartiqo.“ a s původním textem, pokud nějaký je.
- Bez hlavičky server předpokládá dnešních pět typů.
- **Nová appka posílá `kind: post`** pro standardní příspěvek (moje rozhodnutí). Starší appce ho server převede takto:
  - příspěvek jen s textem odejde jako `text`,
  - příspěvek s jednou fotkou odejde jako `photo`,
  - příspěvek s víc médii nebo s videem odejde jako `photo` s první fotkou a textem „+ další v novějším Dartiqo“,
  - příspěvek jen s videem odejde jako zástupný `text`.
- Statistiky a dotazy, které filtrují podle `kind`, berou `post` spolu s `text` a `photo`.
- Nová appka navíc dekóduje neznámý `kind` jako `.unknown(String)` a zobrazí kartu „Aktualizuj Dartiqo“, takže se nerozbije ani při dalších typech.

**Nová a upravená API** (prefix `/api/v1/social`):
- `POST /posts/{id}`: vytvoření (existuje). Tělo dostane `payload` podle typu, `location`, `media[]` (multipart, víc souborů) a u hlasování `choice`.
- `POST /posts/{id}/edit`: úprava textu, lokality, viditelnosti a komentářů.
  - Text i pole typu jdou upravit jen podle `editable()`.
  - **Pravidla úprav** (moje rozhodnutí):
    - Standardní příspěvek, zápas a úspěch: text, lokalita, viditelnost a komentáře jdou upravit kdykoli.
    - Anketa, This or That a Kvíz: do prvního hlasu jde upravit všechno. Potom už ne otázka, možnosti, správná odpověď ani délka, jen lokalita, viditelnost a komentáře.
    - Výzva: do prvního účastníka všechno. Potom jen popis, lokalita, viditelnost a komentáře; disciplína, cíl ani termíny ne.
    - Hledání soupeře: do první nabídky všechno. Potom jen text, lokalita a komentáře.
  - Nastaví `edited_at` a znovu spočítá zmínky a hashtagy.
- `POST /posts/{id}/vote`: existuje.
  - Kvíz přijme jen jednu odpověď a hlas nejde změnit.
  - This or That má jednu odpověď a jde změnit (moje rozhodnutí: jako u ankety s `changeable`).
  - Odpověď u kvízu vrací `correctOptionId` a `explanation` až po hlasu, nebo když hlasování skončí.
- `GET /users/search?q=`: našeptávač pro @. Nejdřív vrací lidi, které sleduji a kteří sledují mě, pak ostatní. Max. 20.
- `GET /tags/{tag}/posts?before=`: feed s hashtagem.
- `POST /posts/{id}/challenge/join`, `POST /posts/{id}/challenge/leave`, `GET /posts/{id}/challenge/leaderboard`.
- `POST /challenges/record`: tělo `{ matchUuid }`. Server najde zápas v hlavní DB (patří hráči a je v okně výzvy), spočítá hodnotu podle disciplíny a cíle a aktualizuje záznamy ve všech aktivních výzvách, kterých se hráč účastní. Klient výsledky neposílá.
- `POST /posts/{id}/opponent/offer`, `POST /posts/{id}/opponent/withdraw`, `POST /posts/{id}/opponent/accept/{publicId}` (jen autor).

**Pravidla na serveru:**
- Hlasovat, přidat se k výzvě a nabídnout se jako soupeř smí jen ten, kdo příspěvek vidí (`inAudience`).
- Autor nehlasuje ve vlastním kvízu.
- Po `closes_at` nebo `ends_at` server zápis odmítne.
- Počítadla (`vote_count`, `voter_count`, `participant_count`) se mění jen v transakci spolu se zápisem.

### 3. Typy

**Standardní příspěvek** (`kind: post`, staré `text` a `photo` se zobrazují stejnou kartou):
- Text do 2000 znaků.
- 0–10 médií (fotky a videa, video max. 60 s, moje rozhodnutí).
- Před zveřejněním je náhled médií jako vodorovný pás s možností přeřadit nebo odebrat.
- Ve feedu je stránkovaný karusel s tečkami.
- **Momenty** (moje rozhodnutí): v doku standardního příspěvku zůstane „Moment“.
  - Vybraný Moment se přidá jako video položka média.
  - Staré příspěvky `kind: moment` se dál zobrazují svou kartou.
  - Nový příspěvek s Momentem se ukládá jako `post`.
- **Video na serveru** (moje rozhodnutí): stejná cesta a limity jako u Momentů. Max. 60 s, komprese v appce před odesláním, server video nepřevádí. Žádná nová práce s videem na serveru navíc.

**Anketa** (`kind: poll`, mode poll):
- Otázka, 2–6 odpovědí.
- Volby: jedna nebo víc odpovědí, délka (1 h, 6 h, 1 den, 3 dny, 7 dní), anonymní, jde změnit hlas.
- Výsledky jsou animované pruhy s procenty a počtem hlasujících. To existuje, jen se přesune do nového systému.

**This or That** (`kind: this_or_that`, mode this_or_that):
- Otázka a přesně 2 možnosti, každá s textem a volitelnou fotkou.
- Karta: dvě poloviny vedle sebe, klepnutím se hlasuje.
- Po hlasu se poloviny animovaně rozdělí podle procent a vítězná se zvýrazní žlutě.
- Délka je volitelná, výchozí bez konce (moje rozhodnutí).

**Kvíz** (`kind: quiz`, mode quiz):
- Otázka, 2–4 odpovědi, označená správná odpověď, volitelné vysvětlení.
- Hned po hlasu se ukáže zeleně správná a červeně moje špatná odpověď a vysvětlení.
- Statistika: kolik procent komunity odpovědělo správně a rozložení odpovědí.
- Před hlasem klient správnou odpověď nemá.

**Výzva** (`kind: challenge`):
- Název (je to `body`), popis, disciplína, cíl, začátek a konec.
- **Disciplíny a cíle** jsou omezené na ty, které server spočítá ze zápasů v hlavní DB:
  - nejvyšší průměr v zápase X01,
  - počet 180 za období,
  - nejvyšší zavření,
  - nejméně šipek na leg,
  - počet vyhraných zápasů.
- Přesný seznam se ověří ve fázi 4 podle toho, co nahraný zápas obsahuje.
- **Formát** (rozhodl uživatel: oboje, autor vybírá u každé výzvy):
  - **Žebříček:**
    - Každý hráč má jednu hodnotu, ta nejlepší (u nejvyššího průměru a zavření maximum, u nejméně šipek na leg minimum, u počtu 180 a výher součet).
    - Pořadí je podle hodnoty. Při shodě rozhoduje, kdo hodnoty dosáhl dřív.
    - Vítězové jsou první tři po `ends_at`.
  - **Cíl:**
    - Autor zadá cílovou hodnotu (např. 10× 180, průměr aspoň 60).
    - U součtových disciplín se za období sčítá, u ostatních stačí jednou dosáhnout.
    - Při prvním dosažení se nastaví `completed_at`.
  - Nabídka formátů podle disciplíny:
    - průměr, nejvyšší zavření a nejméně šipek na leg mají oba formáty a výchozí je žebříček,
    - počet 180 a výher mají oba formáty a výchozí je cíl.
- **Karta:**
  - U žebříčku: odpočet, „Zapojit se“, top 3 a moje pozice.
  - U cíle: odpočet, „Zapojit se“, můj ukazatel průběhu a „X hráčů splnilo“.
  - Celý žebříček nebo seznam těch, kdo splnili, je v detailu.
- **Výsledky:**
  - Po dohrání zápasu, který se nahraje na server, appka zavolá `/challenges/record`.
  - Výsledky ručně zadat nejde.
  - Výzva s disciplínou, kterou nejde spočítat, se vytvořit nedá.

**Sdílení zápasu** (`kind: match`, existuje):
- Formulář: výběr z historie (existuje) a vlastní text.
- Karta: výsledek, průměr na tři šipky, nejvyšší zavření, počet 180 a úspěšnost zavírání. Data už v kartě jsou, jde jen o nový vzhled.
- Nově přibude nabídka „Sdílet“ na obrazovce konce zápasu. Otevře composer s předvybraným zápasem (moje rozhodnutí: tohle přinese nejvíc obsahu).

**Sdílení úspěchu** (`kind: achievement`):
- Výběr z tréninkových achievementů, kariérních úspěchů a osobních rekordů.
- Payload `{ source: training|career|record, key, title, detail, value, date }`.
- **Ověření:**
  - Kariérní úspěch server ověří proti kariérní DB.
  - Tréninkové achievementy a rekordy jsou lokální a server je bere jako tvrzení klienta, stejně jako dnes kartu zápasu. Validuje jen tvar a rozsahy.
- Karta: prémiová grafika s gradientem podle zdroje, velkou ikonou, hodnotou a jemnou animací (lesk a částice). Při zapnutém „Omezit pohyb“ je karta bez animace.

**Hledání soupeře** (`kind: find_opponent`):
- Payload: herní režim (z `MatchOptions`), online nebo offline, preferovaná úroveň (rozsah průměru od–do, volitelně), datum a čas, volitelná lokalita (u offline). Ligu kariéry nepoužívám, protože ji nemá každý hráč (moje rozhodnutí).
- Karta: tlačítko „Beru“ s počtem zájemců. Autor vidí zájemce a jednoho přijme, nabídka se pak zavře.
- **Propojení:**
  - U online hry tlačítko „Hrát“ po přijetí založí online lobby přes stávající API a pozve druhého hráče.
  - U offline hry karta ukáže oběma „Domluveno: @autor × @soupeř“ s datem a místem a odkazy na profily. Přijatý hráč to uvidí na kartě (ve feedu a v detailu) a příspěvek se mu přidá do Uložených (moje rozhodnutí, protože notifikace nejsou).
  - Žádná nová sekce v profilu.
  - Chat přibude, až budou Zprávy.

### 4. Appka

**Model:**
- `SocialPostKind` dostane case pro nové typy a `.unknown(String)` s vlastním dekódováním.
- `SocialPost` dostane:
  - `media: [SocialMedia]?`,
  - `payload` dekódovaný podle typu (`achievement`, `challenge`, `opponent` jako volitelné struktury),
  - `location`, `mentions`, `editedAt`,
  - u `poll` nová pole `mode`, `correctOptionId`, `explanation` a `media` u možností.
- Starší odpověď serveru bez těchto klíčů se dekóduje dál.

**Registr typů:**
- Soubor `Features/Social/PostTypes/SocialPostTypes.swift` je seznam popisů.
- Každý popis má:
  - `kind`,
  - název,
  - krátký popis,
  - SF Symbol,
  - barvu (z palety v `Theme`, každý typ vlastní; žlutá `Theme.brand` zůstane pro standardní příspěvek),
  - `form` (View),
  - `card` (View),
  - `validate`: lokální kontrola, kdy je tlačítko Přidat aktivní.
- Každý typ má složku `PostTypes/<Typ>/` se třemi soubory: `<Typ>Model.swift`, `<Typ>Form.swift` a `<Typ>Card.swift`.
- Feed (`card(post)`) a profil (dlaždice) volají registr místo dnešních `switch`.

**Výběr typu:**
- Tlačítko Přidat ve spodní liště i + v hlavičce feedu otevře bottom sheet (`.presentationDetents([.medium, .large])`).
- V sheetu je mřížka 2×4 dlaždic: barevné kolečko s ikonou, název a jeden řádek popisu.
- Nahoře v sheetu je řádek „Koncepty“, pokud nějaké jsou.
- Klepnutí na typ dá haptiku a sheet se plynule promění v composer daného typu (`matchedGeometryEffect` dlaždice na hlavičku composeru).

**Composer** (společná kostra a formulář typu uprostřed):
- Nahoře: Zavřít, název typu a Přidat.
- Pod tím: autor a viditelnost (existuje).
- Uprostřed: formulář typu.
- Dole v doku: @, #, lokalita, komentáře zapnout/vypnout a Náhled.
- **Náhled** ukáže kartu přesně jako ve feedu (stejná `card` z registru s lokálními daty).
- **@:** při psaní za @ se nad klávesnicí ukáže našeptávač (`/users/search`). Vybraný hráč se v textu zvýrazní.
- **#:** hashtagy se při psaní zvýrazní. Ve feedu se klepnutím otevře feed s tagem.
- **Lokalita:** vyhledávání přes MapKit (`MKLocalSearch`), uloží se název a souřadnice. Lze odebrat.
- **Koncepty** (moje rozhodnutí: jen v telefonu, ne na serveru):
  - Při zavření rozepsaného příspěvku appka nabídne „Uložit koncept“.
  - Koncepty jsou v souboru v Application Support, uloží se kind, text, data formuláře a lokální cesty k médiím.
  - Po zveřejnění se koncept smaže.
- **Úprava:**
  - V menu ⋯ vlastního příspěvku přibude „Upravit“.
  - Otevře stejný composer s předvyplněnými daty, ale jen s poli, která jdou upravit.
  - Karta pak ukazuje „upraveno“.
- Stavy:
  - načítání (odesílání a nahrávání médií s průběhem),
  - chyba (zpráva ze serveru a Zkusit znovu, idempotentní `postID` zůstane),
  - úspěch (haptika a zavření, příspěvek se objeví nahoře ve feedu).

**Karty ve feedu:**
- Každý typ má vlastní kartu v jednotném rámu (autor, akce, lajky, komentáře).
- Prázdný stav a chyba se řeší u interaktivních karet (hlasování selže, výzva skončila).

## Fáze (pořadí podle přínosu obsahu)

Každá fáze je samostatně hotová: projde migrace, API i appka a na konci se mergne. Před každou fází se napíše vlastní implementační plán.

1. **Základ:**
   - registr typů (server i appka), kompatibilita se starší appkou,
   - spodní panel s výběrem typu, nová kostra composeru,
   - standardní příspěvek s více médii, @, #, lokalita, koncepty, náhled, úprava,
   - převedení dnešních typů do registru.
2. **Sdílení zápasu a úspěchu:** nová karta zápasu, „Sdílet“ na konci zápasu, typ úspěch s ověřením kariérních úspěchů.
3. **Hlasování:** společný základ, Anketa převedená do nového composeru, This or That, Kvíz.
4. **Výzva a Hledání soupeře:** tabulky, zápis výsledků ze zápasů, žebříček, nabídky a propojení s online lobby.

## Nechávám na tom, kdo to bude stavět

- Přesné barvy jednotlivých typů v paletě, ikony a texty popisů. Musí sedět k tmavému designu a žluté `Theme.brand`.
- Podoba animací na kartách, pokud dodrží „Omezit pohyb“.
- Velikost a komprese médií při nahrávání (inspirace v `SocialPhotoStorage.php` a nahrávání Momentů).
- Rozdělení PHP kódu na třídy, pokud zůstane registr typů jako jediné místo, kde se typ přidává.
