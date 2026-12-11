# Social Stories – fáze 1: backend – plán implementace

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Serverová část Stories: uložení Story (pozadí + vrstvy), řada pro sledované, zobrazení, reakce, diváci, smazání a tvrdá 24h expirace včetně úklidu souborů.

**Architecture:** Nová podsložka `app/Social/Stories/` (repository, validace vrstev, služba, úklid) vedle stávajícího `SocialService`. Routy přidané do `SocialController`, aby sdílely `requireUser`/`run`/`uuid`. Expirace se hlídá ve všech dotazech (`expires_at > now`), úklid maže řádky i soubory (cron skript + throttlované spuštění z API).

**Tech Stack:** PHP 8.3, MySQL (DB `dartiqo_social`), vlastní test runner `tests/social/run.php`.

**Spec:** `docs/superpowers/specs/2026-12-11-social-stories-design.md` (v repu appky Dartiqo).

**Repo:** backend worktree `/Applications/XAMPP/htdocs/dartiqo/.claude/worktrees/dartiqo-social`. Všechny cesty níže jsou relativní k němu. Testy: `php tests/social/run.php` (očekávaný konec `Social: N ok, 0 chyb`).

## Global Constraints

- Story žije přesně 24 h: `expires_at = created_at + 86400 s`, obojí nastavuje server (`gmdate`, UTC jako zbytek Social). Klient čas neovlivní.
- Žádný endpoint nevrátí ani nezapíše nic k Story s `expires_at <= now` (→ `SocialNotFound`, HTTP 404).
- Řada = já + `circle()` (kamarádi + sledovaní), bez `hiddenAuthors`. Nezávisí na přepínači feedu.
- `audience`: jen `everyone | friends`. `friends` vidí autor a jeho kamarádi (`friendIds`), stejně jako `inAudience` u příspěvků.
- Pozadí: `photo | video | gradient`. Video max **15 000 ms**, MP4/MOV, s posterem.
- Plátno 1080 × 1920 bodů; vrstvy: `x`,`y` ∈ [0,1], `scale` ∈ [0.3, 4], `rotation` ∈ [−2π, 2π], `z` ∈ [0, 99], `v` = 1.
- Max **30 vrstev** na Story, z toho max **10 nálepek Dartiqo** (`match`, `achievement`, `record`, `playWithMe`).
- Max **30 aktivních Stories** na autora (→ `SocialQuotaExceeded`, HTTP 429).
- Média Story se počítají do stejné denní kvóty jako příspěvky (`SocialPayload::DAILY_MEDIA_BYTES`), jedna Story max `SocialPayload::MAX_TOTAL_MEDIA_BYTES`.
- Nálepky Dartiqo validovat **stejně jako odpovídající typy příspěvků** (`SocialPayload::match`, `AchievementType`), ne přísněji.
- Úklid: maže soubory i řádky; z API nejvýš jednou za **10 minut**.
- Texty chyb česky, ve stylu stávajících (`'Neplatná Story.'` apod.).

## Review Focus

1. **Expirace na hraně:** Story, které vyprší mezi načtením řady a `view`/`react`/`media`, musí vrátit 404, ne 500 ani zápis. → test v Task 4 (`story view after expiry 404`).
2. **Soubory po chybě:** když validace vrstev selže až po uložení média, soubory tohoto pokusu se smažou. → test v Task 3 (`failed story leaves no files`).
3. **Soukromí v řadě:** Story `friends` od sledovaného nekamaráda se v řadě neukáže; soukromý profil, který není kamarád, se neukáže vůbec; zablokovaný autor taky ne. → testy v Task 4.
4. **Smazaný/neaktivní hráč v `mention`:** vrstva se při čtení vynechá, Story se dál zobrazí. → test v Task 4 (`mention of inactive user dropped`).
5. **Opakovaný upload se stejným uuid** (retry po výpadku sítě): vrátí existující Story, nevytvoří druhou ani neuloží druhé soubory. → test v Task 3 (`same story uuid is idempotent`).

---

### Task 1: Migrace a repository

**Files:**
- Create: `database/social/migrations/0012_stories.sql`
- Create: `app/Social/Stories/StoryRepository.php`
- Test: `tests/social/run.php` (nový blok `// Stories` těsně před `$photos->delete(null);` na konci)

**Interfaces:**
- Produces (`App\Social\Stories\StoryRepository`, konstruktor `(Database $db)`):
  - `create(array $row): int` – vloží do `social_stories`, vrátí id.
  - `byUuid(string $uuid): ?array` – včetně prošlých (pro idempotenci).
  - `activeByUuid(string $uuid, string $now): ?array` – jen `expires_at > $now`.
  - `activeByAuthors(list<int> $authorIds, string $now): list<array>` – seřazené `created_at ASC, id ASC`.
  - `activeCount(int $authorId, string $now): int`
  - `bytesSince(int $authorId, string $since): int` – součet `bytes` Stories vytvořených od `$since` (i prošlých/smazaných se nepočítá – jen existující řádky).
  - `markViewed(int $storyId, int $viewerId): bool` – `INSERT IGNORE`; vrátí `true`, když vznikl nový řádek; pak `view_count = view_count + 1`.
  - `react(int $storyId, int $viewerId, ?string $emoji): void` – upsert řádku zobrazení s `reaction` (nový řádek taky zvýší `view_count`).
  - `viewsOf(int $viewerId, list<int> $storyIds): array<int, array{reaction: ?string}>` – klíč story id.
  - `viewers(int $storyId, int $limit = 500): list<array{user_id:int, viewed_at:string, reaction:?string}>` – `viewed_at DESC`.
  - `delete(int $storyId): void`
  - `expired(string $now, int $limit): list<array>` – `expires_at <= $now`, `id ASC`.
  - `claimCleanup(string $now, int $everySeconds): bool` – atomický `UPDATE social_maintenance SET ran_at = ? WHERE name = 'stories_cleanup' AND ran_at <= ?`; `true` při 1 ovlivněném řádku.

- [ ] **Step 1: Napiš failing testy**

```php
// Stories
check('stories table', $hasTable('social_stories'));
check('story views table', $hasTable('social_story_views'));
check('maintenance row', (int) $social->pdo()->query("SELECT COUNT(*) FROM social_maintenance WHERE name = 'stories_cleanup'")->fetchColumn() === 1);
$storyRepo = new StoryRepository($social);
$nowS = gmdate('Y-m-d H:i:s');
$sid = $storyRepo->create(['uuid' => uuid(), 'author_id' => $anna, 'background_kind' => 'gradient', 'gradient' => 'dusk', 'layers' => '[]', 'audience' => 'everyone', 'bytes' => 0, 'created_at' => $nowS, 'expires_at' => gmdate('Y-m-d H:i:s', time() + 86400)]);
check('repo active count', $storyRepo->activeCount($anna, $nowS) === 1);
check('repo first view counts', $storyRepo->markViewed($sid, $ben) === true && $storyRepo->markViewed($sid, $ben) === false);
check('repo view_count once', (int) $social->pdo()->query("SELECT view_count FROM social_stories WHERE id = {$sid}")->fetchColumn() === 1);
$storyRepo->react($sid, $ben, '🔥');
check('repo reaction stored', ($storyRepo->viewsOf($ben, [$sid])[$sid]['reaction'] ?? null) === '🔥');
check('repo claim cleanup once', $storyRepo->claimCleanup($nowS, 600) === true && $storyRepo->claimCleanup($nowS, 600) === false);
$storyRepo->delete($sid);
check('repo delete cascades views', (int) $social->pdo()->query("SELECT COUNT(*) FROM social_story_views WHERE story_id = {$sid}")->fetchColumn() === 0);
```

(+ `use App\Social\Stories\StoryRepository;` nahoře.)

- [ ] **Step 2: Spusť, ověř selhání** – `php tests/social/run.php` → chyba na neexistující třídě / tabulce.

- [ ] **Step 3: Migrace `0012_stories.sql`**

```sql
CREATE TABLE IF NOT EXISTS social_stories (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    uuid CHAR(36) NOT NULL,
    author_id BIGINT UNSIGNED NOT NULL,
    background_kind ENUM('photo', 'video', 'gradient') NOT NULL,
    media_path VARCHAR(255) NULL,
    poster_path VARCHAR(255) NULL,
    width SMALLINT UNSIGNED NULL,
    height SMALLINT UNSIGNED NULL,
    duration_ms INT UNSIGNED NULL,
    gradient VARCHAR(16) NULL,
    layers JSON NOT NULL,
    audience ENUM('everyone', 'friends') NOT NULL DEFAULT 'everyone',
    bytes INT UNSIGNED NOT NULL DEFAULT 0,
    view_count INT UNSIGNED NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL,
    expires_at DATETIME NOT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY social_stories_uuid (uuid),
    KEY social_stories_author_expires (author_id, expires_at),
    KEY social_stories_expires (expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS social_story_views (
    story_id BIGINT UNSIGNED NOT NULL,
    viewer_id BIGINT UNSIGNED NOT NULL,
    viewed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reaction VARCHAR(16) NULL,
    PRIMARY KEY (story_id, viewer_id),
    KEY social_story_views_viewer (viewer_id),
    CONSTRAINT social_story_views_story_fk FOREIGN KEY (story_id) REFERENCES social_stories (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS social_maintenance (
    name VARCHAR(32) NOT NULL,
    ran_at DATETIME NOT NULL,
    PRIMARY KEY (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT IGNORE INTO social_maintenance (name, ran_at) VALUES ('stories_cleanup', '2000-01-01 00:00:00');
```

- [ ] **Step 4: `StoryRepository`** podle Interfaces, styl jako `SocialRepository` (`$db->insert`, `fetchAll`, `query`). `claimCleanup` porovnává `ran_at <= gmdate($now − $everySeconds)`.

- [ ] **Step 5: Testy projdou** – `php tests/social/run.php` → `0 chyb`.

- [ ] **Step 6: Commit** – `git add database/social/migrations/0012_stories.sql app/Social/Stories/StoryRepository.php tests/social/run.php && git commit -m "Social: stories tables and repository"`

---

### Task 2: Validace vrstev

**Files:**
- Create: `app/Social/Stories/StoryLayers.php`
- Test: `tests/social/run.php` (blok `// Stories`)

**Interfaces:**
- Consumes: `SocialPayload::match(array)`, `SocialPayload::location(mixed)`, `SocialPostTypes::get('achievement')->validate(array, string)` a `->fill(array &$row, array $data, CreateContext)`, `SocialText::tags(string)`, `SocialPeople::userByPublicId(string)`.
- Produces (`App\Social\Stories\StoryLayers`):
  - `const FONTS = ['classic', 'bold', 'mono', 'serif', 'rounded'];`
  - `const GRADIENTS = ['dusk', 'ember', 'ocean', 'forest', 'violet', 'steel', 'sunrise', 'night'];`
  - `const DARTIQO = ['match', 'achievement', 'record', 'playWithMe'];`
  - `const MAX_LAYERS = 30; const MAX_DARTIQO = 10; const MAX_TEXT = 500;`
  - `static validate(mixed $raw, int $authorId, SocialPeople $people, CreateContext $ctx): list<array>` – `$raw` je JSON string nebo pole; vrací normalizované vrstvy; chyba = `InvalidArgumentException('Neplatná Story.')` (u limitů vlastní text, viz níže).
  - `static present(list<array> $layers, array<int, array> $authorsById): list<array>` – pro `mention` doplní `data.username` z `$authorsById[userId]` nebo vrstvu vynechá; ostatní beze změny; interní `userId` se nevrací.

Pravidla (všechna z Global Constraints + níže):

| type | `data` | `style` |
|---|---|---|
| `text` | `text` 1–500 znaků (trim, ne prázdný) | `font` ∈ FONTS, `color` `#RRGGBB`, `background` ∈ none/solid/translucent, `align` ∈ left/center/right, `size` 16–200, `width` 200–1000 |
| `mention` | `publicId` aktivního hráče ≠ autor → uloží `userId` | `variant` ∈ light/dark/translucent |
| `hashtag` | `tag`, platný když `SocialText::tags('#'.$tag) === [mb_strtolower($tag)]`; uloží lowercase | `variant` |
| `location` | výstup `SocialPayload::location`, nesmí být null | `variant` |
| `time` | `at` ISO 8601 parsovatelný | `variant` |
| `emoji` | `emoji` = právě jeden grafém (`preg_match('/^\X$/u')`), max 16 bajtů | – |
| `match` | snapshot přes `SocialPayload::match` | `variant` |
| `achievement` | jako `AchievementType` (`source` training/career); career se doplní přes `fill` | `variant` |
| `record` | jako `AchievementType` se `source` vynuceným na `record` | `variant` |
| `playWithMe` | `[]` | `variant` |

- `id` musí být uuid (`SocialPayload::isUuid`), unikátní v rámci Story; `v` musí být `1`; neznámý `type` → `'Neplatná Story.'`.
- Víc než 30 vrstev → `'Story může mít nejvýš 30 prvků.'`; víc než 10 Dartiqo → `'Story může mít nejvýš 10 nálepek Dartiqo.'`.
- Číselné hodnoty se uloží jako float/int (ne řetězce); přebytečné klíče v `data`/`style` se zahodí.

- [ ] **Step 1: Failing testy**

```php
$ctxFor = fn (int $who) => new CreateContext(new SocialRepository($social), new SocialPeople($main), $photos, new SocialMediaStorage($photos), $who, uuid(), null, [], [], null);
$layer = fn (string $type, array $data = [], array $style = [], array $extra = []) => ['id' => uuid(), 'type' => $type, 'v' => 1, 'x' => 0.5, 'y' => 0.5, 'scale' => 1, 'rotation' => 0, 'z' => 1, 'data' => $data, 'style' => $style] + $extra;
$text = $layer('text', ['text' => 'Ahoj'], ['font' => 'bold', 'color' => '#FFD60A', 'background' => 'solid', 'align' => 'center', 'size' => 64, 'width' => 900]);
$ok = StoryLayers::validate(json_encode([$text]), $anna, new SocialPeople($main), $ctxFor($anna));
check('layers text kept', $ok[0]['data']['text'] === 'Ahoj' && $ok[0]['style']['font'] === 'bold' && $ok[0]['x'] === 0.5);
check('layers unknown type', throws(fn () => StoryLayers::validate([$layer('gif')], $anna, new SocialPeople($main), $ctxFor($anna))));
check('layers bad version', throws(fn () => StoryLayers::validate([['v' => 2] + $text], $anna, new SocialPeople($main), $ctxFor($anna))));
check('layers x out of range', throws(fn () => StoryLayers::validate([['x' => 1.2] + $text], $anna, new SocialPeople($main), $ctxFor($anna))));
check('layers empty text', throws(fn () => StoryLayers::validate([$layer('text', ['text' => '  '], $text['style'])], $anna, new SocialPeople($main), $ctxFor($anna))));
check('layers bad font', throws(fn () => StoryLayers::validate([$layer('text', ['text' => 'x'], ['font' => 'comic'] + $text['style'])], $anna, new SocialPeople($main), $ctxFor($anna))));
check('layers max 30', throws(fn () => StoryLayers::validate(array_map(fn () => $layer('emoji', ['emoji' => '🎯']), range(1, 31)), $anna, new SocialPeople($main), $ctxFor($anna))));
check('layers max 10 dartiqo', throws(fn () => StoryLayers::validate(array_map(fn () => $layer('playWithMe', [], ['variant' => 'dark']), range(1, 11)), $anna, new SocialPeople($main), $ctxFor($anna))));
check('layers emoji one grapheme', throws(fn () => StoryLayers::validate([$layer('emoji', ['emoji' => '🎯🎯'])], $anna, new SocialPeople($main), $ctxFor($anna))));
check('layers hashtag lowercased', StoryLayers::validate([$layer('hashtag', ['tag' => 'Darts180'], ['variant' => 'light'])], $anna, new SocialPeople($main), $ctxFor($anna))[0]['data']['tag'] === 'darts180');
check('layers mention unknown', throws(fn () => StoryLayers::validate([$layer('mention', ['publicId' => str_repeat('z', 24)], ['variant' => 'light'])], $anna, new SocialPeople($main), $ctxFor($anna))));
$m = StoryLayers::validate([$layer('mention', ['publicId' => str_pad('ben', 24, '0')], ['variant' => 'light'])], $anna, new SocialPeople($main), $ctxFor($anna));
check('layers mention stores user id', $m[0]['data']['userId'] === $ben);
check('layers record bounds', throws(fn () => StoryLayers::validate([$layer('record', ['key' => 'match-average', 'title' => 'Průměr', 'value' => '181'], ['variant' => 'dark'])], $anna, new SocialPeople($main), $ctxFor($anna))));
check('layers record ok', StoryLayers::validate([$layer('record', ['key' => 'match-average', 'title' => 'Průměr', 'value' => '87.5'], ['variant' => 'dark'])], $anna, new SocialPeople($main), $ctxFor($anna))[0]['data']['source'] === 'record');
check('layers duplicate id', throws(fn () => StoryLayers::validate([$text, $text], $anna, new SocialPeople($main), $ctxFor($anna))));
```

- [ ] **Step 2: Ověř selhání.**
- [ ] **Step 3: Implementuj `StoryLayers`** podle tabulky. `achievement`/`record`: zavolej `SocialPostTypes::get('achievement')->validate(['achievement' => $data], '')`, pak `fill($tmpRow, $validated, $ctx)` a z `json_decode($tmpRow['payload'])['achievement']` vezmi výsledek (tím se career doplní ze serveru).
- [ ] **Step 4: Testy projdou.**
- [ ] **Step 5: Commit** – `Social: story layer validation`

---

### Task 3: Vytvoření Story (služba)

**Files:**
- Create: `app/Social/Stories/StoryService.php`
- Test: `tests/social/run.php`

**Interfaces:**
- Consumes: `StoryRepository`, `StoryLayers`, `SocialRepository` (`settings`, `followingIds`, `mediaBytesByAuthorSince`), `SocialPeople` (`friendIds`, `hiddenAuthors`, `users`), `SocialPhotoStorage`, `SocialMediaStorage`, `?SocialCareerAchievements`.
- Produces (`App\Social\Stories\StoryService`, konstruktor `(StoryRepository $stories, SocialRepository $repo, SocialPeople $people, SocialPhotoStorage $photos, ?SocialMediaStorage $media = null, ?SocialCareerAchievements $career = null, ?StoryCleaner $cleaner = null)`):
  - `const LIFETIME = 86400; const MAX_ACTIVE = 30; const MAX_VIDEO_MS = 15000;`
  - `create(int $authorId, string $uuid, array $input, ?string $mediaTmp, ?string $posterTmp): array` – vrátí prezentovanou Story (tvar níže).
  - `present(int $viewerId, array $row, array $authorsById, array $views): array` (private, sdílí Task 4).

Vstup (`$input` z multipartu): `background` (`photo|video|gradient`), `gradient` (klíč z `StoryLayers::GRADIENTS`, jen u gradient), `durationMs`, `width`, `height` (jen video), `layers` (JSON), `audience` (volitelně).

Pravidla:
- `uuid` neplatné → `'Neplatné id Story.'`. Existující uuid: cizí autor → `'Tohle id Story už je obsazené.'`; vlastní → vrátí ji (prošlou → `SocialNotFound('Story už vypršela.')`).
- `audience`: chybí → `settings($authorId)['audience']`, a z `me` se stane `friends`; jiná hodnota než everyone/friends → `'Neplatná viditelnost.'`.
- `activeCount >= 30` → `SocialQuotaExceeded('Najednou můžeš mít nejvýš 30 Stories.')`.
- photo: vyžaduje `$mediaTmp`, uloží `media->photo($authorId, $uuid, 0, $mediaTmp)` (rozměry z výsledku). video: `$mediaTmp` + `$posterTmp`, `durationMs` 1–15000 (jinak `'Video ve Story může mít nejvýš 15 sekund.'`), `media->video(...)`, `media->poster(...)`. gradient: žádný soubor (když přijde, `'Neplatná Story.'`).
- Bajty = velikosti tmp souborů; > `MAX_TOTAL_MEDIA_BYTES` → `TOO_LARGE_MESSAGE`; `repo->mediaBytesByAuthorSince + stories->bytesSince + incoming > DAILY_MEDIA_BYTES` → `SocialQuotaExceeded(DAILY_LIMIT_MESSAGE)`.
- Nejdřív se ověří vstupy, které nepotřebují soubory (uuid, `background`, `gradient`, `durationMs`, `audience`, kvóty), teprve pak se ukládají soubory.
- Pořadí dál jako `SocialService::create`: soubory uložit, vrstvy validovat, vložit řádek; při **jakékoli** výjimce smazat soubory tohoto pokusu; duplicitní uuid (`23000`) → vrátit existující.
- `created_at = gmdate(now)`, `expires_at = gmdate(now + LIFETIME)`.
- Po úspěchu `$this->cleaner?->maybeRun()`.

Tvar prezentované Story (sdílí Task 4 a appka):

```json
{ "id": "uuid", "author": { ...people->users() }, "mine": true,
  "createdAt": "ISO Z", "expiresAt": "ISO Z", "audience": "everyone",
  "background": { "kind": "photo|video|gradient", "gradient": null, "width": 1080, "height": 1920, "durationMs": null, "hasPoster": false },
  "layers": [ ... StoryLayers::present ... ],
  "seen": false, "myReaction": null, "viewCount": 3 }
```

`viewCount` jen když `mine`, jinak klíč chybí. Pro autora je `seen` vždy `true`.

- [ ] **Step 1: Failing testy**

```php
$stories = new StoryService($storyRepo, new SocialRepository($social), new SocialPeople($main), $photos);
$sLayers = json_encode([$text]);
$gid = uuid();
$g = $stories->create($anna, $gid, ['background' => 'gradient', 'gradient' => 'ocean', 'layers' => $sLayers], null, null);
check('story gradient created', $g['id'] === $gid && $g['background']['kind'] === 'gradient' && $g['mine'] === true && $g['viewCount'] === 0);
check('story expires in 24h', abs(strtotime($g['expiresAt']) - strtotime($g['createdAt']) - 86400) <= 1);
check('same story uuid is idempotent', $stories->create($anna, $gid, ['background' => 'gradient', 'gradient' => 'dusk', 'layers' => '[]'], null, null)['background']['gradient'] === 'ocean');
check('story uuid of other author refused', throws(fn () => $stories->create($ben, $gid, ['background' => 'gradient', 'gradient' => 'dusk', 'layers' => '[]'], null, null)));
check('story bad gradient', throws(fn () => $stories->create($anna, uuid(), ['background' => 'gradient', 'gradient' => 'pink', 'layers' => '[]'], null, null)));
check('story audience me refused', throws(fn () => $stories->create($dana, uuid(), ['background' => 'gradient', 'gradient' => 'dusk', 'layers' => '[]', 'audience' => 'me'], null, null)));
$svc->saveSettings($dana, ['audience' => 'me']);
check('story default audience me becomes friends', $stories->create($dana, uuid(), ['background' => 'gradient', 'gradient' => 'dusk', 'layers' => '[]'], null, null)['audience'] === 'friends');
$svc->saveSettings($dana, ['audience' => 'everyone']);
$tmpS = tempnam(sys_get_temp_dir(), 'sto');
imagejpeg(imagecreatetruecolor(1080, 1920), $tmpS);
$p = $stories->create($dana, uuid(), ['background' => 'photo', 'layers' => '[]'], $tmpS, null);
check('story photo scaled', $p['background']['kind'] === 'photo' && $p['background']['height'] === 1600);
check('story photo needs file', throws(fn () => $stories->create($dana, uuid(), ['background' => 'photo', 'layers' => '[]'], null, null)));
check('story video too long', throws(fn () => $stories->create($dana, uuid(), ['background' => 'video', 'durationMs' => 15001, 'layers' => '[]'], $tmpS, $tmpS)));
$failId = uuid();
imagejpeg(imagecreatetruecolor(100, 100), $tmpS);
check('failed story refused', throws(fn () => $stories->create($dana, $failId, ['background' => 'photo', 'layers' => '[{"type":"gif"}]'], $tmpS, null)));
check('failed story leaves no files', glob($photos->absolute(SocialPhotoStorage::DIR . '/' . $dana) . '/' . $failId . '*') === []);
$social->query('UPDATE social_stories SET expires_at = ? WHERE uuid = ?', [gmdate('Y-m-d H:i:s', time() + 86400), $gid]);
for ($i = $storyRepo->activeCount($ben, gmdate('Y-m-d H:i:s')); $i < 30; $i++) {
    $stories->create($ben, uuid(), ['background' => 'gradient', 'gradient' => 'dusk', 'layers' => '[]'], null, null);
}
check('story max 30 active', throws(fn () => $stories->create($ben, uuid(), ['background' => 'gradient', 'gradient' => 'dusk', 'layers' => '[]'], null, null), SocialQuotaExceeded::class));
```

- [ ] **Step 2: Ověř selhání.**
- [ ] **Step 3: Implementuj `StoryService::create` a `present`.**
- [ ] **Step 4: Testy projdou.**
- [ ] **Step 5: Commit** – `Social: create a story`

---

### Task 4: Řada, zobrazení, reakce, diváci, smazání, média

**Files:**
- Modify: `app/Social/Stories/StoryService.php`
- Test: `tests/social/run.php`

**Interfaces:**
- Produces (`StoryService`):
  - `tray(int $viewerId): array{authors: list<array{author: array, stories: list<array>, allSeen: bool, latestAt: string}>}` – autoři = já + (`friendIds` ∪ `followingIds`) − `hiddenAuthors`, jen ti s aktivní Story viditelnou pro diváka (audience). Pořadí: já (když mám Story) první; pak `allSeen = false` podle `latestAt DESC`; pak `allSeen = true` podle `latestAt DESC`. Stories uvnitř autora `createdAt ASC`. Na začátku `$this->cleaner?->maybeRun()`.
  - `view(int $viewerId, string $uuid): void` – autorovo vlastní zobrazení se nezapisuje.
  - `react(int $viewerId, string $uuid, mixed $emoji): void` – emoji ∈ `SocialService::EMOJIS` nebo `null`/`''` (zruší); autor nemůže reagovat na svoji (`'Na svoji Story reagovat nejde.'`).
  - `viewers(int $viewerId, string $uuid): list<array{author: array, viewedAt: string, reaction: ?string}>` – jen autor, jinak `SocialNotFound('Story neexistuje.')`.
  - `delete(int $viewerId, string $uuid): void` – jen autor; smaže soubory (`media_path`, `poster_path`) a řádek.
  - `mediaFile(int $viewerId, string $uuid, bool $poster): ?array{0: string, 1: string}` – absolutní cesta + MIME (`image/jpeg` / `media->videoMime`), `null` u gradientu nebo chybějícího posteru.
  - Společný privátní `visible(int $viewerId, string $uuid): array` – aktivní + autor není skrytý + audience; jinak `SocialNotFound('Story neexistuje.')`.

- [ ] **Step 1: Failing testy** (autoři z dřívějška: anna–cyril kamarádi, cyril soukromý)

```php
$svc->follow($ben, str_pad('anna', 24, '0'), true);
$svc->follow($ben, str_pad('cyril', 24, '0'), true);
$friendsOnly = $stories->create($anna, uuid(), ['background' => 'gradient', 'gradient' => 'dusk', 'layers' => '[]', 'audience' => 'friends'], null, null);
$cyrilStory = $stories->create($cyril, uuid(), ['background' => 'gradient', 'gradient' => 'dusk', 'layers' => '[]'], null, null);
$tray = $stories->tray($ben);
$trayIds = fn (array $t) => array_merge(...array_map(fn ($a) => array_column($a['stories'], 'id'), $t['authors']));
check('tray first is me', $tray['authors'][0]['author']['username'] === 'ben');
check('tray shows followed public', in_array($gid, $trayIds($tray), true));
check('tray hides friends-only of non-friend', !in_array($friendsOnly['id'], $trayIds($tray), true));
check('tray hides private non-friend', !in_array($cyrilStory['id'], $trayIds($tray), true));
check('tray hides not followed', !in_array($p['id'], $trayIds($tray), true));
check('friend sees friends-only', in_array($friendsOnly['id'], $trayIds($stories->tray($cyril)), true));
$entryOf = fn (array $t, string $name) => array_values(array_filter($t['authors'], fn ($a) => $a['author']['username'] === $name))[0] ?? null;
$storyIn = fn (array $t, string $id) => array_values(array_filter(array_merge(...array_map(fn ($a) => $a['stories'], $t['authors'])), fn ($s) => $s['id'] === $id))[0] ?? null;
check('tray anna unseen before view', $entryOf($stories->tray($ben), 'anna')['allSeen'] === false);
$stories->view($ben, $gid);
check('story seen flag', $storyIn($stories->tray($ben), $gid)['seen'] === true);
check('tray anna all seen', $entryOf($stories->tray($ben), 'anna')['allSeen'] === true);
$stories->view($anna, $gid);
check('own view not recorded', $storyRepo->viewsOf($anna, [(int) $storyRepo->byUuid($gid)['id']]) === []);
check('react bad emoji', throws(fn () => $stories->react($ben, $gid, '🍕')));
$stories->react($ben, $gid, '🎯');
check('viewers for author', $stories->viewers($anna, $gid)[0]['reaction'] === '🎯' && $stories->viewers($anna, $gid)[0]['author']['username'] === 'ben');
check('viewers hidden from others', throws(fn () => $stories->viewers($ben, $gid), SocialNotFound::class));
check('react own refused', throws(fn () => $stories->react($anna, $gid, '🎯')));
$mentionStory = $stories->create($anna, uuid(), ['background' => 'gradient', 'gradient' => 'dusk', 'layers' => json_encode([$layer('mention', ['publicId' => str_pad('dana', 24, '0')], ['variant' => 'light'])])], null, null);
$main->query("UPDATE users SET status = 'deleted' WHERE id = ?", [$dana]);
check('mention of inactive user dropped', ($storyIn($stories->tray($ben), $mentionStory['id'])['layers'] ?? null) === []);
$main->query("UPDATE users SET status = 'active' WHERE id = ?", [$dana]);
$social->query('UPDATE social_stories SET expires_at = ? WHERE uuid = ?', [gmdate('Y-m-d H:i:s', time() - 1), $gid]);
check('story view after expiry 404', throws(fn () => $stories->view($ben, $gid), SocialNotFound::class));
check('expired not in tray', !in_array($gid, $trayIds($stories->tray($ben)), true));
check('expired media 404', throws(fn () => $stories->mediaFile($ben, $gid, false), SocialNotFound::class));
check('delete only author', throws(fn () => $stories->delete($ben, $friendsOnly['id']), SocialNotFound::class));
$stories->delete($dana, $p['id']);
check('delete removes story', $storyRepo->byUuid($p['id']) === null);
```

- [ ] **Step 2: Ověř selhání.**
- [ ] **Step 3: Implementuj metody** podle Interfaces (jeden dotaz `activeByAuthors`, jeden `viewsOf`, jeden `people->users` pro autory + zmíněné uživatele).
- [ ] **Step 4: Testy projdou.**
- [ ] **Step 5: Commit** – `Social: story tray, views, reactions and delete`

---

### Task 5: Úklid prošlých Stories

**Files:**
- Create: `app/Social/Stories/StoryCleaner.php`
- Create: `scripts/social-stories-cleanup.php`
- Modify: `README.md` backendu (sekce Social: cron řádek)
- Test: `tests/social/run.php`

**Interfaces:**
- Produces (`App\Social\Stories\StoryCleaner`, konstruktor `(StoryRepository $stories, SocialMediaStorage $media)`):
  - `const EVERY = 600; const BATCH = 200;`
  - `run(): int` – opakuje `expired(now, BATCH)` dokud něco vrací: smaže `media_path` a `poster_path` (ignoruje chybějící soubor), pak `delete(id)`. Vrátí počet smazaných.
  - `maybeRun(): void` – když `claimCleanup(now, EVERY)` → `run()`; výjimky zaloguje přes `error_log` a spolkne (nesmí shodit API).
- Skript: `php scripts/social-stories-cleanup.php` → `"Smazáno prošlých Stories: N\n"`, exit 0. Cron v README: `*/15 * * * * php /cesta/scripts/social-stories-cleanup.php`.

- [ ] **Step 1: Failing testy**

```php
$cleaner = new StoryCleaner($storyRepo, new SocialMediaStorage($photos));
imagejpeg(imagecreatetruecolor(100, 100), $tmpS);
$old = $stories->create($anna, uuid(), ['background' => 'photo', 'layers' => '[]'], $tmpS, null);
$oldRow = $storyRepo->byUuid($old['id']);
$social->query('UPDATE social_stories SET expires_at = ? WHERE id = ?', [gmdate('Y-m-d H:i:s', time() - 60), $oldRow['id']]);
check('cleaner deletes expired', $cleaner->run() >= 1 && $storyRepo->byUuid($old['id']) === null);
check('cleaner deletes file', !is_file($photos->absolute((string) $oldRow['media_path'])));
check('cleaner keeps active', $storyRepo->byUuid($friendsOnly['id']) !== null);
$withCleaner = new StoryService($storyRepo, new SocialRepository($social), new SocialPeople($main), $photos, null, null, $cleaner);
$old2 = $stories->create($anna, uuid(), ['background' => 'gradient', 'gradient' => 'dusk', 'layers' => '[]'], null, null);
$social->query('UPDATE social_stories SET expires_at = ? WHERE uuid = ?', [gmdate('Y-m-d H:i:s', time() - 60), $old2['id']]);
$social->query("UPDATE social_maintenance SET ran_at = '2000-01-01 00:00:00' WHERE name = 'stories_cleanup'");
$withCleaner->tray($ben);
check('tray triggers throttled cleanup', $storyRepo->byUuid($old2['id']) === null);
$old3 = $stories->create($anna, uuid(), ['background' => 'gradient', 'gradient' => 'dusk', 'layers' => '[]'], null, null);
$social->query('UPDATE social_stories SET expires_at = ? WHERE uuid = ?', [gmdate('Y-m-d H:i:s', time() - 60), $old3['id']]);
$withCleaner->tray($ben);
check('cleanup throttled to 10 minutes', $storyRepo->byUuid($old3['id']) !== null);
```

- [ ] **Step 2: Ověř selhání.**
- [ ] **Step 3: Implementuj `StoryCleaner`, skript a README.**
- [ ] **Step 4: Testy projdou; ručně** `php scripts/social-stories-cleanup.php` → `Smazáno prošlých Stories: 0` (dev DB po migraci `php scripts/social-migrate.php`).
- [ ] **Step 5: Commit** – `Social: clean up expired stories`

---

### Task 6: API routy

**Files:**
- Modify: `app/Controllers/Api/SocialController.php`
- Modify: `routes/web.php` (za blok `/api/v1/social/...`)
- Test: ruční `curl` proti lokálnímu XAMPP (stejně jako u předchozích fází; controller nemá automatické testy)

**Interfaces:**
- Consumes: `StoryService` (Task 3–5).
- Produces (HTTP, všechny vyžadují přihlášení, odpovědi `{ok: true, ...}`, chyby přes stávající `run()`):

| Metoda a cesta | Controller | Odpověď |
|---|---|---|
| `GET /api/v1/social/stories` | `stories` | `{ok, authors: [...]}` (tvar `tray`) |
| `POST /api/v1/social/stories/{id}` | `storeStory` | `{ok, story}`; multipart: pole z Task 3, soubory `media` a `poster` |
| `POST /api/v1/social/stories/{id}/view` | `viewStory` | `{ok}` |
| `POST /api/v1/social/stories/{id}/react` | `reactStory` | `{ok}`; pole `emoji` |
| `GET /api/v1/social/stories/{id}/viewers` | `storyViewers` | `{ok, viewers: [...]}` |
| `POST /api/v1/social/stories/{id}/delete` | `destroyStory` | `{ok}` |
| `GET /api/v1/social/stories/{id}/media` | `storyMedia` | soubor (`FileResponse::send`), `?poster=1` pro poster |

- Privátní `storyService(): StoryService` jako `service()`, s `new StoryCleaner(...)` a `new SocialCareerAchievements(career_db())`.
- `storeStory` použije stejnou kontrolu `SocialPayload::bodyTooLarge` a stejné ošetření `UPLOAD_ERR_INI_SIZE` jako `store` (jednotlivé soubory `$_FILES['media']`, `$_FILES['poster']`).
- `storyMedia` vrací 404 při `SocialNotFound` nebo chybějícím souboru, jako `media`.

- [ ] **Step 1: Přidej routy a metody.**
- [ ] **Step 2: `php -l`** na oba soubory → `No syntax errors detected`.
- [ ] **Step 3: Ruční ověření** s tokenem testovacího účtu z lokální DB: `GET /stories` → `{"ok":true,"authors":[]}`; `POST /stories/<uuid>` s `background=gradient&gradient=dusk&layers=[]` → `story.id`; znovu `GET /stories` → jeden autor; `POST .../delete` → `ok`; `GET .../media` u gradientu → 404.
- [ ] **Step 4: Celá sada** `php tests/social/run.php` → `0 chyb`.
- [ ] **Step 5: Commit** – `Social: stories API`

---

## Další fáze

Plány fází 2–4 (appka: řada a přehrávač, builder s textem, nálepky) se napíšou po dokončení této fáze, až bude API ověřené, stejně jako u typů příspěvků.
