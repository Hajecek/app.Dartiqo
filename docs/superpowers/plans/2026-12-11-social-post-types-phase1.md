# Social typy příspěvků, fáze 1 (Základ): implementační plán

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Cíl:** Postavit základ typů příspěvků:
- registr typů na serveru i v appce,
- kompatibilitu se starší appkou,
- spodní panel s výběrem typu,
- novou kostru composeru,
- standardní příspěvek s více médii, @, #, lokalitou, koncepty, náhledem a úpravou.

**Architektura:**
- **Server:** každý typ je jedna PHP třída v `app/Social/Types/`, kterou volá registr `SocialPostTypes`.
  - Neměnný obsah typu jde do `social_posts.payload`.
  - Média, zmínky a hashtagy mají vlastní tabulky.
- **Appka:**
  - Každý typ je popsaný v `SocialPostTypes.swift` (ikona, barva, název, popis, formulář, karta).
  - Feed, profil i composer volají registr místo `switch` přes druhy.

**Technologie:**
- PHP 8 (vlastní framework, PDO, MariaDB) a test runner `tests/social/run.php`,
- SwiftUI pro iOS 27, PhotosUI, MapKit (`MKLocalSearch`), Swift Testing (`DartiqoTests`).

**Spec:** `docs/superpowers/specs/2026-12-11-social-post-types-design.md` (sekce Návrh 1–4 a Fáze 1).

## Globální pravidla

**Repozitáře:**
- **Backend:**
  - worktree `/Applications/XAMPP/htdocs/dartiqo/.claude/worktrees/dartiqo-social`, větev `claude/dartiqo-social`,
  - PHP binárka `/Applications/XAMPP/xamppfiles/bin/php`,
  - testy `php tests/social/run.php` (zakládá vlastní `*_test` DB),
  - migrace `php scripts/social-migrate.php`.
- **App:** worktree `/Users/hajecek/Desktop/Apps/Dartiqo/.claude/worktrees/dartiqo-social-home-screen-cf6ca1`.
  - Build:

    ```
    xcodebuild -project Dartiqo.xcodeproj -scheme Dartiqo -destination 'id=DB053693-2CCD-4278-B004-672790F8E07F' -derivedDataPath /private/tmp/claude-501/s/326150852198/scratchpad/dd build -quiet
    ```

  - Testy: stejný příkaz s `test -only-testing:DartiqoTests/<Suite>`.

**Kód a obsah:**
- Všechny texty v UI jsou česky. Texty jednoho typu jsou na jednom místě (v jeho popisu nebo formuláři), ne rozházené.
- Barvy se berou z `Theme` (žlutá `Theme.brand` je standardní příspěvek), ne natvrdo nové hex hodnoty v obrazovkách.
- Animace respektují `accessibilityReduceMotion`.
- Žádná mock data. Všechno jde přes API a DB.

**Limity:**
- Standardní příspěvek: max. 10 médií. Video max. 60 s a max. `MomentStorage::MAX_VIDEO_BYTES` (30 MB). Server video nepřevádí.
- Text: max. 2000 znaků (`SocialPayload::MAX_BODY`).
- Hashtag: max. 40 znaků, malými písmeny, bez `#`. Unicode písmena, číslice a `_`.
- Lokalita: název max. 120 znaků, souřadnice volitelně.

**Kompatibilita a git:**
- Starší appka (bez hlavičky `X-Social-Kinds`) nesmí dostat jiný `kind` než `text`, `photo`, `moment`, `match` nebo `poll`.
- Po změně kódu v appce `graphify update .`. `graphify-out` se necommituje.
- Commity končí řádkem `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Hotové větve se fast-forward mergují do `main` (bez PR). Push jen po výslovném souhlasu uživatele.

## Na co se zaměřit při kontrole

1. **Starší appka a feed s novými příspěvky:** feed bez hlavičky, ve kterém je `post` s více fotkami, videem nebo jen textem, vrátí jen staré druhy a appka ho celý dekóduje. Test je v Task 6.
2. **Opakované odeslání téhož `uuid`:** to se stane po výpadku uprostřed nahrávání médií. Nevznikne druhý příspěvek ani osiřelé soubory a při chybě zápisu do DB se nahrané soubory smažou. Test je v Task 3.
3. **@ a # na hraně:**
   - `@neexistuje` se neuloží jako zmínka,
   - `#Šipky!` se uloží jako `šipky`,
   - `email@domena.cz` zmínka není,
   - stejný tag dvakrát se uloží jednou.
   Test je v Task 4.
4. **Úprava cizího příspěvku nebo ankety po hlasování:** server odmítne. U ankety po prvním hlasu projde jen lokalita, viditelnost a komentáře. Test je v Task 5.
5. **Příliš velké nebo dlouhé video a 11. médium:** server vrátí českou chybu a nic neuloží. Appka nedovolí vybrat víc než 10 médií a video delší než 60 s. Test je v Task 3, v appce kontrola v Task 10.

---

### Task 1: Migrace 0007

**Soubory:**
- Vytvořit `database/social/migrations/0007_post_types.sql` (backend).
- Upravit `tests/social/run.php`: přidat kontroly po migraci.

**Rozhraní:**
- Vytváří schéma podle specu, sekce Návrh 1:
  - `social_posts.kind` VARCHAR(24) NOT NULL,
  - `payload` JSON NULL (s `CHECK json_valid`),
  - `edited_at` DATETIME NULL,
  - `location_name` VARCHAR(120) NULL,
  - `location_lat` DECIMAL(9,6) NULL a `location_lng` DECIMAL(9,6) NULL.
- `social_post_media`:
  - sloupce `id` PK AI, `post_id` FK CASCADE, `position` TINYINT UNSIGNED, `type` ENUM('photo','video','moment'), `path` VARCHAR(255) NULL, `thumb_path` VARCHAR(255) NULL, `moment_client_id` CHAR(36) NULL, `width` SMALLINT UNSIGNED NULL, `height` SMALLINT UNSIGNED NULL, `duration_ms` INT UNSIGNED NULL,
  - UNIQUE (`post_id`, `position`).
- `social_post_mentions`: `post_id` FK CASCADE, `user_id`, PK obou a index (`user_id`, `post_id`).
- `social_post_tags`: `post_id` FK CASCADE, `tag` VARCHAR(40), PK obou a index (`tag`, `post_id`).

- [ ] **Krok 1:** Do `run.php` hned za migraci přidej kontroly:
  - `check('kind is varchar', ...)`: `information_schema.COLUMNS.DATA_TYPE` pro `social_posts.kind` je `varchar`,
  - `check('media table', ...)`, `check('mentions table', ...)`, `check('tags table', ...)`: tabulky existují,
  - `check('old kinds still insert', ...)`: vložení postu s `kind='poll'` projde.
- [ ] **Krok 2:** Spusť `php tests/social/run.php`. Očekávání: FAIL u čtyř nových kontrol.
- [ ] **Krok 3:** Napiš `0007_post_types.sql`. Úvodní komentář je česky jako u 0004.
- [ ] **Krok 4:** Spusť `php tests/social/run.php`. Očekávání: žádný FAIL.
- [ ] **Krok 5:** Spusť `php scripts/social-migrate.php` na dev DB `dartiqo_social` a ověř `select kind, count(*) from social_posts group by kind`. Stejné počty jako před migrací (text 2, match 1, poll 1, nebo aktuální stav).
- [ ] **Krok 6:** Commit `Social: migration for post types, media, mentions and tags`.

### Task 2: Registr typů na serveru

**Soubory:**
- Vytvořit:
  - `app/Social/Types/SocialPostType.php` (interface),
  - `app/Social/Types/SocialPostTypes.php` (registr),
  - `app/Social/Types/TextType.php`, `PhotoType.php`, `MomentType.php`, `MatchType.php`, `PollType.php`, `PostType.php`.
- Upravit:
  - `app/Social/SocialPayload.php`: `post()` deleguje validaci druhu na registr. Společná pole (body, audience, comments, location) zůstanou tady.
  - `app/Social/SocialService.php`: `create()` a `presentPost()` volají registr místo `if ($kind === ...)`.

**Rozhraní:**

```php
interface SocialPostType {
    public function kind(): string;
    /** @param array<string,mixed> $input  @return array<string,mixed> normalizovaná data typu */
    public function validate(array $input, string $body): array;
    /** Doplní řádek postu (payload, snapshoty) před uložením. @param array<string,mixed> $row */
    public function fill(array &$row, array $data, CreateContext $ctx): void;
    /** Uloží pomocné tabulky po vložení postu (anketa). */
    public function afterInsert(int $postId, array $data, CreateContext $ctx): void;
    /** Část odpovědi API pro tento typ. @return array<string,mixed> */
    public function present(array $row, PresentContext $ctx): array;
    /** @return list<string> pole upravitelná teď: body|location|audience|comments */
    public function editable(array $row, PresentContext $ctx): array;
    /** Druh pro starší appku (null = zástupný text). */
    public function legacy(array $row, array $media): ?string;
}
```

- `SocialPostTypes::get(string $kind): SocialPostType`: neznámý druh vyhodí `InvalidArgumentException('Neznámý druh příspěvku.')`.
- `SocialPostTypes::LEGACY = ['text','photo','moment','match','poll']`.
- `CreateContext` a `PresentContext` jsou malé readonly třídy, které nesou `SocialRepository`, `SocialPeople`, úložiště a `viewerId`. Jejich obsah určí implementátor.

- [ ] **Krok 1:** Do `run.php` přidej testy:
  - `check('registry knows post', SocialPostTypes::get('post')->kind() === 'post')`,
  - `check('registry rejects foo', throws(fn () => SocialPostTypes::get('foo')))`,
  - `check('post needs body or media', throws(fn () => $service->create($uid, uuid(), ['kind' => 'post', 'body' => ''], null)))`.
- [ ] **Krok 2:** Spusť `php tests/social/run.php`. Očekávání: FAIL, protože třídy neexistují.
- [ ] **Krok 3:** Implementuj rozhraní a registr. Přenes logiku dnešních pěti druhů beze změny chování (existující testy v `run.php` musí projít bez úprav).
  - `PostType` zatím přijme jen text.
  - Média, zmínky a hashtagy přidají Task 3 a Task 4.
- [ ] **Krok 4:** Spusť `php tests/social/run.php`. Očekávání: všechny kontroly projdou, žádný FAIL.
- [ ] **Krok 5:** Commit `Social: post type registry on the server`.

### Task 3: Média u standardního příspěvku

**Soubory:**
- Vytvořit `app/Social/SocialMediaStorage.php`.
  - Fotky ukládá přes `SocialPhotoStorage`.
  - Videa jen přesune do `storage/social/video/{userId}/{uuid}-{position}.mp4`.
  - Video přijme jen MIME `video/mp4` nebo `video/quicktime`.
  - Video má max. `MomentStorage::MAX_VIDEO_BYTES`.
- Upravit:
  - `SocialController::store`: čte `$_FILES['media']` jako pole souborů a pole `mediaMeta` (JSON `[{type:"photo"|"video"|"moment", momentId?, durationMs?, width?, height?}]` ve stejném pořadí).
  - `PostType::validate/fill/afterInsert`.
  - `SocialRepository`: `insertMedia(int $postId, array $items)` a `media(array $postIds): array<int, list<array>>`.
  - `SocialService::presentPost`: pole `media`.
- Nová routa `GET /api/v1/social/posts/{id}/media/{position}` (a `?thumb=1`), stejná kontrola viditelnosti jako `photo`.

**Rozhraní:**
- Položka média v odpovědi API:

  ```
  {"position":0,"type":"photo|video|moment","width":1200,"height":1600,"durationMs":null,"url":"/api/v1/social/posts/{uuid}/media/0","thumbUrl":"...","moment":{...}|null}
  ```

  - U `moment` je `moment` = `MomentRepository::present(...)` a `url` je null (appka přehraje přes Moment).
- Starý post s `photo_path` vrací v `media` jednu položku `photo` s URL na dnešní `/photo` routu.
- Limity jsou v `SocialPayload`: `MAX_MEDIA = 10`, `MAX_VIDEO_MS = 60000`.

- [ ] **Krok 1:** Do `run.php` přidej testy:
  - `post with 2 photos stores 2 media`: použij testovací JPEG generovaný přes GD jako v existujících testech fotek. Očekávání: `count($post['media']) === 2`, pozice 0 a 1.
  - `11 media rejected`: chyba `Příspěvek může mít nejvýš 10 fotek a videí.` a v DB žádný post.
  - `video over 60 s rejected`: `durationMs` 61000. Chyba `Video může mít nejvýš 60 sekund.`
  - `retry same uuid returns same post`: druhé volání `create` se stejným uuid vrátí stejné `id` a počet řádků v `social_post_media` se nezmění.
  - `failed insert deletes files`: vynucená chyba po uložení souborů (např. neplatný `momentId` u druhé položky). Na disku po volání nezůstane žádný soubor z první položky.
  - `legacy photo post presents one media item`.
- [ ] **Krok 2:** Spusť `php tests/social/run.php`. Očekávání: FAIL u nových testů.
- [ ] **Krok 3:** Implementuj úložiště, repo metody, routu a presenter.
  - Soubory se ukládají před transakcí.
  - Při výjimce se všechny smažou (stejný vzor jako dnešní `photos->delete` v `create`).
- [ ] **Krok 4:** Spusť `php tests/social/run.php`. Očekávání: žádný FAIL.
- [ ] **Krok 5:** Commit `Social: up to 10 photos and videos in a post`.

### Task 4: Zmínky, hashtagy, lokalita, hledání hráčů a feed s tagem

**Soubory:**
- Vytvořit `app/Social/SocialText.php`:
  - `static mentions(string $body): list<string>`: handly bez `@`, malými písmeny, unikátní,
  - `static tags(string $body): list<string>`.
- Upravit:
  - `SocialService::create`: uloží zmínky (jen existující hráče přes `SocialPeople::byHandles(list<string>): array<string,int>`), tagy a lokalitu.
  - `presentPost`: `mentions: [{handle, publicId}]`, `location: {name, lat, lng}|null`, `editedAt: iso|null`.
  - `SocialPayload::location(mixed): ?array`.
- Nové routy:
  - `GET /api/v1/social/users/search?q=` → `SocialService::searchUsers(int $viewerId, string $q): list<author>`. Max. 20 výsledků, nejdřív sledovaní a sledující, prázdné `q` vrátí sledované.
  - `GET /api/v1/social/tags/{tag}/posts?before=` → `SocialService::tagFeed(int $viewerId, string $tag, ?int $before): array`. Stejný tvar a filtr viditelnosti jako `feed`.

**Rozhraní:** regexy, ze kterých se vychází (mění jen ty, kdo je potřebují doladit):
- zmínka `/(?<![\p{L}\p{N}_.])@([a-z0-9_.]{3,30})/iu`,
- tag `/(?<![\p{L}\p{N}_])#([\p{L}\p{N}_]{1,40})/u` a pak `mb_strtolower`.

- [ ] **Krok 1:** Do `run.php` přidej testy:
  - `SocialText::tags('Hra #Šipky! a #šipky #501')` vrátí `['šipky','501']`,
  - `SocialText::mentions('ahoj @testik a mail@domena.cz @testik')` vrátí `['testik']`,
  - `post s @neexistuje` uloží 0 zmínek, `post s @{existující}` uloží 1 a `mentions[0].publicId` sedí,
  - `tagFeed('šipky')` vrátí jen posty s tagem a respektuje `audience = me` (cizí soukromý post nevrátí),
  - `searchUsers` s `q='tes'` vrátí testovacího hráče a nevrátí zablokovaného nebo smazaného,
  - lokalita s názvem 121 znaků vyhodí chybu, s `lat` 91 vyhodí chybu, bez lokality vrátí `location === null`.
- [ ] **Krok 2:** Spusť `php tests/social/run.php`. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj. Přidej routy do `routes/web.php` vedle ostatních social rout.
- [ ] **Krok 4:** Spusť `php tests/social/run.php`. Očekávání: žádný FAIL.
- [ ] **Krok 5:** Commit `Social: mentions, hashtags, location, player search and tag feed`.

### Task 5: Úprava příspěvku

**Soubory:**
- Upravit:
  - `SocialService`: `edit(int $viewerId, string $uuid, array $input): array`,
  - `SocialController`: `edit`,
  - `routes/web.php`: `POST /api/v1/social/posts/{id}/edit`,
  - `editable()` v typech.

**Rozhraní:**
- Vstup: `{body?, location?|null, audience?, comments?}`.
- Cizí nebo neexistující post vyhodí `SocialNotFound`.
- Pole, které typ teď nedovolí, vyhodí `InvalidArgumentException('Tohle už po zveřejnění upravit nejde.')`.
- Po úpravě textu se znovu spočítají zmínky a tagy a nastaví se `edited_at = UTC_TIMESTAMP()`.
- Odpověď `{ok, post}`. Presenter přidá `editable: list<string>` jen u vlastních postů.
- Pravidla z fáze 1:
  - `post`, `text`, `photo`, `moment`, `match`: body, location, audience a comments jde upravit vždy,
  - `poll`: do prvního hlasu všechno, potom jen location, audience a comments.

- [ ] **Krok 1:** Do `run.php` přidej testy:
  - `edit own post body` změní body a `editedAt !== null` a přepočítá tagy (starý tag zmizí z `tagFeed`),
  - `edit foreign post` vyhodí `SocialNotFound`,
  - `edit poll body after vote` vyhodí chybu, `edit poll location after vote` projde.
- [ ] **Krok 2:** Spusť `php tests/social/run.php`. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj.
- [ ] **Krok 4:** Spusť `php tests/social/run.php`. Očekávání: žádný FAIL.
- [ ] **Krok 5:** Commit `Social: edit a post`.

### Task 6: Kompatibilita se starší appkou

**Soubory:**
- Upravit `SocialController` (přečte hlavičku `X-Social-Kinds` a předá ji službě) a `SocialService::presentPost`.

**Rozhraní:**
- `SocialService` dostane `setClientKinds(?list<string>)`. Null znamená `SocialPostTypes::LEGACY`.
- Pokud `kind` postu klient nezná:
  - zavolá se `legacy()`,
  - `post` jen s textem → `text`,
  - `post` s ≥1 fotkou → `photo` s první fotkou (pole `photo` jako dnes). Když je médií víc nebo je mezi nimi video, k `body` se přidá řádek `\n\n+ další v novějším Dartiqo`.
  - `post` jen s videem nebo Momentem, a jakýkoli další neznámý druh → `text` s body `Tenhle příspěvek potřebuje novější Dartiqo.`, a když má původní text, ještě `\n\n` a ten text.

- [ ] **Krok 1:** Do `run.php` přidej testy:
  - feed bez nastavených kinds obsahuje jen druhy z `LEGACY` pro posty `post` (text, 1 fotka, 2 fotky, video),
  - u 2 fotek je `kind === 'photo'` a body končí `+ další v novějším Dartiqo`,
  - s kinds obsahujícími `post` se vrací `kind === 'post'` a plné `media`.
- [ ] **Krok 2:** Spusť `php tests/social/run.php`. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj.
- [ ] **Krok 4:** Spusť `php tests/social/run.php`. Očekávání: žádný FAIL.
- [ ] **Krok 5:** Commit `Social: older apps get new posts in a shape they understand`.
- [ ] **Krok 6:** Spusť `php tests/social/run.php` naposledy celý. Pak fast-forward merge `claude/dartiqo-social` do backend `main`.
  - Když se `main` posunul, nejdřív rebase.
  - Neber s sebou cizí rozdělanou práci ve worktree `htdocs/dartiqo` (větev `claude/match-archive-endpoint`, kterou servíruje Apache). Tam merge `main` udělej jen s výslovným souhlasem uživatele.

### Task 7: Model a API v appce

**Soubory:**
- Upravit `Dartiqo/Data/Online/SocialAPI.swift`.
- Vytvořit test `DartiqoTests/SocialPostDecodeTests.swift`.

**Rozhraní:**
- `SocialPostKind`:
  - přidá case `post`,
  - přidá `unknown(String)`,
  - ruční `init(from:)` / `encode(to:)`,
  - `static let supported: [SocialPostKind] = [.text, .photo, .moment, .match, .poll, .post]`,
  - `CaseIterable` se nahradí `supported`.
- `struct SocialMedia: Codable, Equatable, Identifiable`:
  - `position: Int`, `type: Kind` (`photo`, `video`, `moment`), `width: Int?`, `height: Int?`, `durationMs: Int?`, `url: String?`, `thumbUrl: String?`, `moment: SocialMoment?`,
  - `id` = position.
- `struct SocialLocation: Codable, Equatable`: `name: String`, `lat: Double?`, `lng: Double?`.
- `struct SocialMention: Codable, Equatable`: `handle: String`, `publicId: String`.
- `SocialPost` přidá volitelná pole `media: [SocialMedia]?`, `location: SocialLocation?`, `mentions: [SocialMention]?`, `editedAt: String?`, `editable: [String]?`.
- `SocialDraft`:
  - přidá `media: [SocialDraftMedia]` (`enum SocialDraftMedia { case photo(Data), video(URL, durationMs: Int), moment(UUID) }`) a `location: SocialLocation?`,
  - `photo: Data?` zůstane pro kompatibilitu volajících a mapuje se na `media`.
- `SocialAPI`:
  - `create(id:draft:)` pošle multipart s `media[]` a `mediaMeta`, když jsou média,
  - nově `edit(id: String, body: String?, location: SocialLocation??, audience: SocialAudience?, comments: SocialCommentPolicy?) async throws -> SocialPost`,
  - nově `searchUsers(_ q: String) async throws -> [SocialAuthor]`,
  - nově `tagFeed(_ tag: String, before: Int?) async throws -> FeedResponse` (stejný typ jako dnešní feed),
  - všechny požadavky posílají hlavičku `X-Social-Kinds` = `SocialPostKind.supported` spojené čárkou,
  - multipart helper umí víc souborů (`files: [(name, filename, mime, data)]`).

- [ ] **Krok 1:** Napiš testy v `SocialPostDecodeTests` (Swift Testing):
  - `unknownKind`: post s `"kind":"quiz"` se dekóduje jako `.unknown("quiz")` a stránka feedu se dvěma posty (jeden neznámý) dekóduje oba,
  - `legacyPhoto`: post bez `media` má `media == nil` a `photo` dál funguje,
  - `postWithMedia`: `"kind":"post"` se dvěma médii (photo, video `durationMs` 12000), `location.name == "Praha"`, `mentions.first?.handle == "testik"`.
- [ ] **Krok 2:** Spusť `xcodebuild ... test -only-testing:DartiqoTests/SocialPostDecodeTests`. Očekávání: FAIL (build chyba nebo testy).
- [ ] **Krok 3:** Implementuj model a API. Dnešní `switch` přes `SocialPostKind` v celé appce doplň o `.post` (stejně jako `.text`/`.photo`) a `.unknown` (karta „Aktualizuj Dartiqo“, kterou dodá Task 12; zatím `EmptyView`).
- [ ] **Krok 4:** Spusť testy. Očekávání: PASS a build bez chyb.
- [ ] **Krok 5:** Commit `Social: app model for post types, media, mentions and location`.

### Task 8: Registr typů v appce a spodní panel s výběrem typu

**Soubory:**
- Vytvořit:
  - `Dartiqo/Features/Social/PostTypes/SocialPostTypes.swift`,
  - `Dartiqo/Features/Social/PostTypes/SocialTypePickerSheet.swift`.
- Upravit `SocialHomeView.swift` (tlačítko Přidat ve spodní liště a + v hlavičce feedu otevřou sheet místo composeru) a `SocialComposeRequest.swift` (`start` nese `SocialPostKind`).

**Rozhraní:**

```swift
struct SocialPostTypeInfo: Identifiable {
    let kind: SocialPostKind
    let title: String        // "Příspěvek"
    let subtitle: String     // "Text, fotky a videa"
    let icon: String         // SF Symbol
    let tint: Color
    var id: String { kind.rawValue }
}
enum SocialPostTypes {
    /// Typy, které jdou teď vytvořit, v pořadí na panelu.
    static let creatable: [SocialPostTypeInfo]
    static func info(_ kind: SocialPostKind) -> SocialPostTypeInfo?
    /// Obsah karty ve feedu podle druhu (bez rámu s autorem a akcemi).
    /// Ve fázi 1 vrací dnešní obsah karet; Task 12 sem přidá kartu `post` a `unknown`.
    @MainActor @ViewBuilder static func content(for post: SocialPost) -> some View
}
```

- Ve fázi 1 je v `creatable`:
  - Příspěvek (`post`, `Theme.brand`, `square.and.pencil`),
  - Anketa (`poll`, dnešní builder),
  - Zápas (`match`, dnešní výběr).
- Další typy přibudou ve svých fázích. Žádné „Brzy“ dlaždice.
- Sheet:
  - `.presentationDetents([.medium, .large])`,
  - mřížka 2 sloupců s dlaždicemi (barevné kolečko s ikonou, název, jeden řádek popisu),
  - nahoře řádek „Koncepty (N)“, pokud `SocialDraftStore.shared.drafts` není prázdné (z Task 11, do té doby skrytý),
  - klepnutí dá haptiku (`.sensoryFeedback(.selection)`) a callback `onPick(SocialPostKind)`.

- [ ] **Krok 1:** Implementuj registr a sheet. Napoj tlačítko Přidat a + na sheet, výběr otevře composer se `start`.
- [ ] **Krok 2:** Build. Očekávání: bez chyb.
- [ ] **Krok 3:** V simulátoru: Přidat otevře panel se třemi dlaždicemi a klepnutí na Anketu otevře dnešní builder ankety. Screenshot.
- [ ] **Krok 4:** Commit `Social: bottom sheet to pick a post type`.

### Task 9: Kostra composeru

**Soubory:**
- Upravit `SocialComposerView.swift`. Rozdělí se na kostru a formulář typu.
- Vytvořit `PostTypes/Post/SocialPostForm.swift` (zatím jen text a dnešní dok).

**Rozhraní:**
- `SocialComposerView(kind: SocialPostKind, editing: SocialPost? = nil, draft: SocialSavedDraft? = nil, onPosted:)`.
- Kostra drží:
  - autora a publikum (dnešní),
  - text a jeho limit,
  - spodní dok se společnými tlačítky (@, #, lokalita, komentáře, Náhled),
  - odeslání s idempotentním `postID`.
- Formulář typu je samostatné View, které dostane `Binding<SocialDraft>` a vrátí `isValid`.
- Anketa a Zápas používají dnešní části (`SocialPollBuilder`, výběr zápasu) zabalené jako formulář.
- Přechod ze sheetu do composeru: `matchedGeometryEffect` ikony typu do hlavičky composeru. Při „Omezit pohyb“ je přechod obyčejný.

- [ ] **Krok 1:** Refaktoruj composer bez změny chování dnešních příloh (fotka, Moment, zápas, anketa).
- [ ] **Krok 2:** Build. Očekávání: bez chyb.
- [ ] **Krok 3:** V simulátoru vytvoř textový příspěvek a anketu na dev serveru `127.0.0.1:8099`. Oba se objeví ve feedu. Pak je smaž (testovací data se uklízí).
- [ ] **Krok 4:** Commit `Social: composer shell with a form per post type`.

### Task 10: Standardní příspěvek: média, @, #, lokalita, náhled

**Soubory:**
- Upravit `PostTypes/Post/SocialPostForm.swift`.
- Vytvořit:
  - `PostTypes/Post/SocialMediaStrip.swift` (náhled médií),
  - `Features/Social/Composer/SocialMentionSuggestions.swift`,
  - `Features/Social/Composer/SocialLocationPicker.swift`,
  - `Features/Social/Composer/SocialComposeText.swift` (zvýraznění @ a #).

**Rozhraní:**
- **Výběr médií:**
  - `PhotosPicker(selection:, maxSelectionCount: 10 - media.count, matching: .any(of: [.images, .videos]))`,
  - Moment přes dnešní výběr Momentů.
- **Video:**
  - Načte se přes `Transferable` jako soubor.
  - Délka přes `AVURLAsset.load(.duration)`. Nad 60 s se zobrazí alert `Video může mít nejvýš 60 sekund.` a nepřidá se.
  - Komprese přes `AVAssetExportSession` preset `AVAssetExportPreset1280x720` do mp4.
- **Fotky:** stejné zmenšení jako dnes.
- **Náhledový pás:**
  - vodorovně, 84 pt dlaždice,
  - ✕ odebere,
  - přetažení (`.draggable` / `.dropDestination`) mění pořadí,
  - u videa je odznak s délkou.
- **@:** když text u kurzoru končí `@abc`, nad dokem se ukáže seznam `searchUsers("abc")` s debounce 250 ms a max. 6 řádky. Klepnutí doplní `@handle `.
- **Zvýraznění:** `@handle` a `#tag` se v editoru barví `Theme.brand` (`AttributedString` v `TextEditor`).
- **Lokalita:**
  - sheet s polem hledání a `MKLocalSearch.Request(naturalLanguageQuery:)`, výsledky jako seznam,
  - výběr uloží `SocialLocation`,
  - v kostře se ukáže štítek s ✕.
- **Komentáře:** přepínač v doku přepíná `SocialCommentPolicy.everyone/off`. Dnešní výběr „kamarádi“ zůstane v nastavení publika.
- **Náhled:** sheet, ve kterém je karta z registru (`SocialPostTypes.content(for:)` v dnešním rámu `SocialPostCard`) nad lokálním `SocialPost` sestaveným z draftu. Média se ukáží z lokálních dat.
- **Stavy:**
  - odesílání s ukazatelem průběhu (počet nahraných / celkem),
  - chyba se zprávou ze serveru a „Zkusit znovu“ (stejné `postID`),
  - úspěch s haptikou `.success` a zavřením.

- [ ] **Krok 1:** Implementuj.
- [ ] **Krok 2:** Build. Očekávání: bez chyb.
- [ ] **Krok 3:** V simulátoru vytvoř příspěvek se 2 fotkami, `@testik`, `#test` a lokalitou „Praha“.
  - Ve feedu se ukáže karusel, zvýraznění a lokalita.
  - Zkus vybrat 11. fotku (nejde).
  - Pak příspěvek smaž.
- [ ] **Krok 4:** Commit `Social: post with several photos and videos, mentions, hashtags and location`.

### Task 11: Koncepty

**Soubory:**
- Vytvořit:
  - `Dartiqo/Features/Social/Composer/SocialDraftStore.swift`,
  - test `DartiqoTests/SocialDraftStoreTests.swift`.

**Rozhraní:**

```swift
struct SocialSavedDraft: Codable, Identifiable, Equatable {
    var id: UUID
    var kind: SocialPostKind
    var body: String
    var location: SocialLocation?
    var audience: SocialAudience
    var comments: SocialCommentPolicy
    var mediaFiles: [String]      // názvy souborů ve složce konceptu
    var formData: Data?           // JSON formuláře typu (anketa, zápas)
    var updatedAt: Date
}
@MainActor final class SocialDraftStore: ObservableObject {
    static let shared: SocialDraftStore
    init(directory: URL)          // pro testy
    @Published private(set) var drafts: [SocialSavedDraft]   // nejnovější první
    func save(_ draft: SocialSavedDraft, media: [Data]) throws
    func media(for draft: SocialSavedDraft) -> [Data]
    func delete(_ id: UUID)
}
```

- Ukládá do `Application Support/SocialDrafts/{id}/draft.json` a médií vedle.
- Max. 20 konceptů. Nejstarší se při překročení smaže.
- Composer při zavření rozepsaného příspěvku nabídne „Uložit koncept“, „Zahodit“ a „Pokračovat“.
- Po zveřejnění se koncept smaže.

- [ ] **Krok 1:** Napiš testy (dočasná složka):
  - `saveAndReload`: nová instance store se stejnou složkou vrátí koncept a jeho 2 média byte po bytu,
  - `deleteRemovesFiles`,
  - `keepsTwentyNewest`: po 21 uloženích jich je 20 a chybí nejstarší.
- [ ] **Krok 2:** Spusť `xcodebuild ... test -only-testing:DartiqoTests/SocialDraftStoreTests`. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj store. Napoj ho do composeru a do řádku „Koncepty“ ve sheetu (Task 8). Řádek otevře seznam a klepnutí otevře composer s konceptem.
- [ ] **Krok 4:** Spusť testy. Očekávání: PASS.
- [ ] **Krok 5:** Commit `Social: drafts`.

### Task 12: Karta standardního příspěvku, feed s tagem a karta „Aktualizuj“

**Soubory:**
- Vytvořit:
  - `PostTypes/Post/SocialPostMediaCarousel.swift`,
  - `PostTypes/SocialUnknownCard.swift`,
  - `Features/Social/SocialTagFeedView.swift`.
- Upravit:
  - `SocialPostCard.swift` (obsah karty z registru, text s klikatelnými @ a #, řádek lokality, „upraveno“),
  - `SocialProfileViews.swift` (dlaždice `post` s první fotkou nebo jako textová dlaždice).

**Rozhraní:**
- **Karusel:**
  - `TabView(.page)` s tečkami,
  - výška podle poměru první položky, omezená na 4:5 až 1,91:1,
  - video jako `VideoPlayer` se ztlumeným autoplayem, když je karta vidět,
  - Moment přes dnešní přehrávač Momentu.
- **Text:**
  - `AttributedString` s odkazy `dartiqo-social://user/{publicId}` a `dartiqo-social://tag/{tag}`,
  - `.environment(\.openURL)` otevře profil nebo `SocialTagFeedView(tag:)`.
- **Lokalita:** řádek `mappin` a název pod textem.
- **Upraveno:** u času „· upraveno“, když je `editedAt`.
- **`SocialTagFeedView`:** stejné karty a stránkování jako profil, titulek `#tag`, prázdný stav „Zatím žádné příspěvky s #tag“, chyba s „Zkusit znovu“.
- **`SocialUnknownCard`:** ikona, „Tenhle příspěvek potřebuje novější Dartiqo“ a tlačítko do App Store (`itms-apps://` s id appky z existující konfigurace, nebo bez tlačítka, když id není).

- [ ] **Krok 1:** Implementuj.
- [ ] **Krok 2:** Build. Očekávání: bez chyb.
- [ ] **Krok 3:** V simulátoru:
  - příspěvek s 2 fotkami se listuje,
  - klepnutí na `#test` otevře feed s tagem,
  - klepnutí na `@testik` otevře profil.
  - Testovací příspěvky pak smaž.
- [ ] **Krok 4:** Commit `Social: post card with carousel, tappable mentions and hashtags, tag feed`.

### Task 13: Úprava příspěvku v appce

**Soubory:**
- Upravit menu ⋯ vlastního příspěvku v `SocialPostCard.swift` a `SocialComposerView.swift` (režim `editing`).

**Rozhraní:**
- „Upravit“ je v menu jen když `post.mine` a `editable` není prázdné.
- Composer v režimu úprav:
  - předvyplní text, lokalitu, publikum a komentáře,
  - pole mimo `editable` jsou vidět, ale zamčená s popiskem „Po zveřejnění už nejde změnit“,
  - média a formulář typu jsou jen pro čtení,
  - Uložit zavolá `SocialAPI.edit` a nahradí post ve feedu i v profilu (stejně jako dnes po lajku).

- [ ] **Krok 1:** Implementuj.
- [ ] **Krok 2:** Build. Očekávání: bez chyb.
- [ ] **Krok 3:** V simulátoru uprav text vlastního příspěvku a přidej `#novy`. Karta ukáže „upraveno“ a nový tag funguje. Testovací příspěvek smaž.
- [ ] **Krok 4:** Commit `Social: edit your own post`.

### Task 14: Závěrečné ověření a merge

- [ ] **Krok 1:** Backend `php tests/social/run.php`. Očekávání: žádný FAIL.
- [ ] **Krok 2:** App `xcodebuild ... test -only-testing:DartiqoTests/SocialPostDecodeTests -only-testing:DartiqoTests/SocialDraftStoreTests`. Očekávání: PASS.
- [ ] **Krok 3:** Starší chování:
  - `curl` na `/api/v1/social/feed` bez hlavičky `X-Social-Kinds` (token testovacího účtu) vrátí jen staré druhy,
  - s hlavičkou vrátí `post`.
- [ ] **Krok 4:** V dev DB ověř, že po testech nezůstaly testovací příspěvky, média ani follow řádky.
- [ ] **Krok 5:** `graphify update .`. Fast-forward merge appky do `main` (při posunu nejdřív rebase).
- [ ] **Krok 6:** Uživateli shrnout výsledek a zeptat se na push obou repozitářů.
