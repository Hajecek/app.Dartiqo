# Social typy příspěvků, fáze 2 (Sdílení zápasu a úspěchu): implementační plán

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Cíl:**
- Nový typ příspěvku **Úspěch** (`kind: achievement`) ze tří zdrojů: tréninkové achievementy, kariérní úspěchy (ověřené serverem) a osobní rekordy.
- **Nová karta zápasu.**
- Tlačítko **„Sdílet“ na konci zápasu**, které otevře composer s předvybraným zápasem.

**Architektura:**
- **Server:**
  - Nová třída `AchievementType` v registru.
  - Obsah se poprvé ukládá do `social_posts.payload`.
  - Kariérní úspěch server ověří v kariérní DB (`career_db()`) přes vlastníka kariéry a klíč úspěchu. Název, popis a datum pak vezme z DB, ne od klienta.
- **Appka:**
  - Typ přibude do registru (`SocialPostKind`, `SocialPostTypes`, composer, koncepty).
  - Výběr úspěchu má tři sekce.
  - Karta úspěchu je prémiová a animovaná.
  - Composer jde otevřít jako sheet přímo z obrazovky konce zápasu.

**Technologie:** PHP 8 (vlastní framework, PDO, MariaDB) s `tests/social/run.php`, SwiftUI pro iOS 27 a Swift Testing (`DartiqoTests`).

**Spec:** `docs/superpowers/specs/2026-12-11-social-post-types-design.md` (Návrh 3: „Sdílení zápasu“ a „Sdílení úspěchu“; Fáze 2). Fáze 1 je hotová (`main`).

## Globální pravidla

**Repozitáře:**
- **Backend:** worktree `/Applications/XAMPP/htdocs/dartiqo/.claude/worktrees/dartiqo-social`, větev `claude/dartiqo-social`. Testy spouští `/Applications/XAMPP/xamppfiles/bin/php tests/social/run.php`.
- **App:** worktree `/Users/hajecek/Desktop/Apps/Dartiqo/.claude/worktrees/dartiqo-social-home-screen-cf6ca1`, větev `claude/dartiqo-social-home-screen-cf6ca1`.
  - Build: `xcodebuild -project Dartiqo.xcodeproj -scheme Dartiqo -destination 'id=DB053693-2CCD-4278-B004-672790F8E07F' -derivedDataPath /private/tmp/claude-501/s/326150852198/scratchpad/dd build -quiet`.
  - Testy: totéž s `test -only-testing:DartiqoTests/<Suite>`.

**Kód:**
- V každém repu se před čtením kódu ptej grafu (`graphify query "…"`). Po změnách v appce spusť `graphify update .`. `graphify-out/` se necommituje.
- Texty v UI jsou česky a u každého typu na jednom místě.
- Barvy jen z `Theme`. Nová barva se přidá jako pojmenovaná do `Theme`, ne jako hex ve view.
- Animace respektují `accessibilityReduceMotion`.
- Žádná mock data. Všechno jde přes API a DB nebo přes skutečná lokální data appky.

**Data a limity:**
- Payload úspěchu: `{ source: "training"|"career"|"record", key, title, detail?, value?, date? }`.
  - `key`: `[a-z0-9-]{1,120}`.
  - `title`: 1–80 znaků.
  - `detail`: max 160 znaků.
  - `value`: řetězec, max 24 znaků.
  - `date`: `YYYY-MM-DD`.
  - Kariérní úspěch navíc nese `careerId` (24 hex znaků, veřejné id kariéry).
- Ověření kariérního úspěchu:
  - Kariéra musí patřit autorovi (`career_saves.user_id`, `status = 'active'`).
  - Úspěch s `achievement_key` musí v té kariéře existovat. Jinak server vrátí 422 „Tenhle úspěch v tvé kariéře není.“
- Tréninkový úspěch a rekord server bere jako tvrzení klienta (jako kartu zápasu). Hlídá jen tvar a rozsahy.
- Klíče rekordů a rozsahy hodnot:

  | Klíč | Rozsah |
  |---|---|
  | `match-average` | 0–180 |
  | `best-visit` | 1–180 |
  | `highest-checkout` | 2–170 |
  | `leg-darts` | 9–200 |

**Kompatibilita:**
- Starší appka bez `achievement` v `X-Social-Kinds` dostane zástupný text („Tenhle příspěvek potřebuje novější Dartiqo.“ a případně text příspěvku).
- Nová appka posílá `achievement` v `SocialPostKind.supported`.

**Úpravy:** u úspěchu jde upravit text, lokalitu, publikum a komentáře. Payload po zveřejnění upravit nejde.

**Postup:**
- Fakta o kódu, na kterých plán stojí, jsou v sekci **Výchozí stav** níže.
- Commit každého tasku končí řádkem `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Merge do `main` dělá controller.

## Review Focus

1. **Podvržený kariérní úspěch:** cizí `careerId`, neexistující `key` nebo vlastní `title` u existujícího klíče. Server musí odmítnout cizí kariéru i neznámý klíč a název vždy přepsat hodnotou z DB. → testy v Tasku 2.
2. **Hráč bez kariéry nebo nepřihlášený:**
   - sekce Kariéra ve výběru ukáže prázdný stav, ne chybu ani pád,
   - „Sdílet“ na konci zápasu se nepřihlášenému neukáže. → Task 6 a Task 8.
3. **Starší appka dostane `achievement`:** feed se nerozbije a ukáže zástupný text. → test v Tasku 1.
4. **Koncept s úspěchem se po znovuotevření obnoví** (formData). → test v Tasku 3.
5. **Rekord bez data** (starší data) jde sdílet bez data. Karta pak datum neukáže, ale nespadne. → test v Tasku 4 a náhled v Tasku 5.

---

## Výchozí stav (zjištěno v kódu)

### Backend

**Registr typů:**
- `app/Social/Types/SocialPostType.php` je rozhraní s metodami:
  - `kind()`,
  - `validate(array $input, string $body): array`,
  - `fill(array &$row, array $data, CreateContext $ctx)`,
  - `afterInsert(...)`,
  - `present(array $row, PresentContext $ctx): array`,
  - `editable(array $row, PresentContext $ctx): array`,
  - `legacy(array $row, array $media): ?string`.
- `AbstractType` dává výchozí chování.
- Registr je `SocialPostTypes::get()`; nový typ se přidá do seznamu instancí. `LEGACY` drží pět starých druhů.
- `legacy()` vracející `null` znamená zástupný text pro starší appku.

**Payload:** sloupec `payload` existuje (migrace 0007), ale zatím ho nic nezapisuje. Feed čte `SELECT p.*`, takže `$row['payload']` je k dispozici.

**Kariérní DB:**
- Je dostupná přes `career_db()` (`app/Support/helpers.php`).
- Tabulka `career_achievements` má sloupce `id`, `career_id`, `type`, `title`, `detail`, `career_tournament_id`, `game_date`, `achievement_key` a unikátní klíč `(career_id, achievement_key)`.
- Vlastníka určuje `career_saves(id, public_id CHAR(24), user_id, status)`.
- API `GET /api/v1/careers/{publicId}/achievements` (`CareerQueries::achievements`, `app/Career/Engine/CareerQueries.php:457`) vrací `{type, title, detail, date, tournament_id}`, **bez `achievement_key`**.

**Testy:**
- `tests/social/run.php` připravuje testovací DB `dartiqo_social_main_test` a `dartiqo_social_test`. Kariérní DB nenastavuje, takže `career_db()` by sáhla na skutečnou `dartiqo_carreer`.
- `tests/career/run.php` ukazuje, jak testovací kariérní DB založit: `putenv('CAREER_DB_DATABASE=…')` a `CareerMigrator` nad `database/career/migrations`.

### App

**Registr a composer:**
- `SocialPostKind` (`Data/Online/SocialAPI.swift:19`) má `supported`.
- `SocialDraft` (`SocialAPI.swift:495`) a `SocialPost` (`SocialAPI.swift:293`).
- `SocialComposerView` (`Features/Social/Composer/SocialComposerView.swift`) má pevné `switch` přes druh:
  - init a start,
  - `hasContent`, `formIsValid`, placeholder, dock, titulek, `typeForm`,
  - pole pro odeslání, optimistický post,
  - `saveDraft` (formData) a obnovu konceptu.
- Formulář splňuje `SocialPostTypeForm` (`PostTypes/SocialPostTypeForm.swift`).
- Registr dlaždic je `SocialPostTypes.creatable` a karty se kreslí přes `SocialPostTypes.content(for:)`.

**Tréninkové úspěchy:**
- Katalog je `TrainingAchievements` (`Core/Training/TrainingRewards.swift:141`): `keys`, `title(_:)`, `symbol(_:)`, bez popisů.
- Odemčené úspěchy jsou v `store.data.achievementUnlocks` (`AchievementUnlock`: `owner`, `key`, `unlockedAt`) s filtrem `owner == store.profile?.id`.

**Kariérní úspěchy:**
- `CareerAchievement` (`Data/Online/CareerModels.swift:477`) má pole `type`, `title`, `detail`, `date`, `tournamentId`.
- Načítají se přes `CareerAPI.achievements(careerID)` s `store.careerID`.

**Rekordy:**
- `PlayerStats` (`Core/Game/PlayerStats.swift`) má `bestMatchAverage`, `bestVisit`, `checkout.highest` a `bestLegDarts`, zatím bez data a bez zápasu.
- Zobrazuje je `PlayerStatsView.recordItems` (`Features/Profile/PlayerStatsView.swift:~460`).

**Zápas:**
- `SocialMatchCard` je v `SocialAPI.swift:164` a staví se přes `SocialMatchCard(match:)` (`SocialAPI.swift:1027`).
- Kartu kreslí `SocialMatchCardView` (`Features/Social/SocialMatchCardView.swift`), dlaždici v profilu `matchTile` (`SocialProfileViews.swift:484`).

**Konec zápasu:**
- Je to `MatchView.result(_:)` (`Features/Match/MatchView.swift:4120`).
- Tlačítka jsou v `resultActions` (4831) a `localResultActions` (4853).
- Composer se zatím nedá otevřít zvenku Social.

---

### Task 1: Server: typ Úspěch (tvar, payload, kompatibilita)

**Soubory:**
- Vytvořit `app/Social/Types/AchievementType.php`.
- Upravit `app/Social/Types/SocialPostTypes.php` (registrace).
- Testy: `tests/social/run.php`.

**Rozhraní:**
- **Produkuje:**
  - `kind: "achievement"`.
  - Vstup tvoření je `achievement`: objekt nebo JSON řetězec s payloadem podle Globálních pravidel.
  - Odpověď příspěvku obsahuje klíč `achievement: {source, key, title, detail, value, date, careerId?}`.
- `AchievementType::validate` normalizuje a validuje tvar.
  - Chyby jsou `InvalidArgumentException` s českou zprávou: „Chybí údaje úspěchu.“, „Neznámý zdroj úspěchu.“, „Neplatný úspěch.“
  - Pro `source: record` hlídá klíč a rozsah hodnoty z tabulky (hodnota je číslo v řetězci).
  - Pro `career` zatím jen tvar `careerId` a `key`. Ověření v DB přidá Task 2.
- `fill` zapíše `$row['payload'] = json_encode(['achievement' => …], JSON_UNESCAPED_UNICODE)`.
- `present` vrátí `['achievement' => …]` z `payload`.
- `legacy()` vrací `null`.
- `editable` zůstane výchozí.

- [ ] **Krok 1:** Napiš testy:
  - `achievement training round-trip`: vytvoření `['kind'=>'achievement','body'=>'Hotovo','achievement'=>['source'=>'training','key'=>'first-180','title'=>'První 180','date'=>'2026-12-01']]`. Příspěvek má `kind === 'achievement'` a `achievement['title'] === 'První 180'`.
  - `achievement record range`:
    - `record` + `best-visit` + `value '181'` vyhodí výjimku,
    - `'180'` projde,
    - neznámý klíč rekordu vyhodí výjimku.
  - `achievement rejects bad shape`:
    - chybějící `achievement`, neznámý `source`, prázdný `title` a `title` delší než 80 znaků vyhodí výjimku,
    - datum `2026-13-40` vyhodí výjimku.
  - `old client sees achievement as placeholder`: služba s `setClientKinds(null)` vrátí ve feedu pro tento příspěvek `kind === 'text'` a body začínající „Tenhle příspěvek potřebuje novější Dartiqo.“.
  - `achievement editable`: autor dostane `editable` s `body`, `location`, `audience` a `comments`.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL (neznámý druh).
- [ ] **Krok 3:** Implementuj `AchievementType` a zaregistruj ho.
- [ ] **Krok 4:** Spusť testy. Očekávání: 0 chyb.
- [ ] **Krok 5:** Commit `Social: achievement post type on the server`.

### Task 2: Server: ověření kariérního úspěchu a klíč v kariérním API

**Soubory:**
- Vytvořit `app/Social/SocialCareerAchievements.php`.
- Upravit:
  - `app/Social/Types/AchievementType.php`,
  - `app/Social/Types/CreateContext.php`,
  - `SocialService` / `SocialController` (předání závislosti),
  - `app/Career/Engine/CareerQueries.php` (`achievement_key` → `key` v odpovědi).
- Testy:
  - `tests/social/run.php` (testovací kariérní DB),
  - `tests/career/run.php`, pokud kontroluje tvar odpovědi úspěchů.

**Rozhraní:**
- **Produkuje:**
  - `final class SocialCareerAchievements { public function __construct(Database $career); public function find(int $userId, string $careerPublicId, string $key): ?array }`. Vrací `['title','detail','date']`, nebo `null`, když kariéra nepatří uživateli, není `active`, nebo klíč neexistuje.
  - `CreateContext` dostane `?SocialCareerAchievements $career`. V produkci se sestaví z `career_db()`.
  - `AchievementType::validate`/`fill` pro `source: career`:
    - zavolá `find(authorId, careerId, key)`,
    - `null` → `InvalidArgumentException('Tenhle úspěch v tvé kariéře není.')`,
    - jinak přepíše `title`/`detail`/`date` hodnotami z DB.
    - Validace bez `authorId` nestačí, ověření se proto dělá ve `fill` (má `$ctx->authorId`).
  - Kariérní API úspěchů vrací u každé položky navíc `key` (= `achievement_key`).
- **Testy:**
  - `tests/social/run.php` nastaví `putenv('CAREER_DB_DATABASE=' . (getenv('SOCIAL_CAREER_TEST_DB') ?: 'dartiqo_social_career_test'))` před `Application::create()`.
  - Musí hlídat, že název končí `_test`.
  - Smaže tabulky a spustí `CareerMigrator` nad `database/career/migrations` (stejně jako `tests/career/run.php`).
  - Testovací kariéru a úspěch vloží přímo SQL.

- [ ] **Krok 1:** Napiš testy:
  - `career achievement verified`: vlastní aktivní kariéra s úspěchem `key 'title-2027'` → příspěvek se vytvoří.
  - `career achievement title from DB`: klient pošle `title 'Podvrh'` → `achievement['title']` je název z DB.
  - `foreign career rejected`: kariéra jiného uživatele → výjimka se zprávou „Tenhle úspěch v tvé kariéře není.“
  - `unknown key rejected`: neexistující klíč → výjimka.
  - `inactive career rejected`: `status != 'active'` → výjimka.
  - `career api exposes key`: `CareerQueries::achievements` vrátí položku s `key === 'title-2027'`.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj ověření, závislost a `key` v API.
- [ ] **Krok 4:** Spusť `tests/social/run.php` i `tests/career/run.php`. Očekávání: 0 chyb v obou.
- [ ] **Krok 5:** Commit `Social: verify shared career achievements against the career`.

### Task 3: App: model úspěchu a API

**Soubory:**
- Upravit:
  - `Dartiqo/Data/Online/SocialAPI.swift`,
  - `Dartiqo/Data/Online/CareerModels.swift` (`CareerAchievement.key: String?`).
- Test: `DartiqoTests/SocialPostDecodeTests.swift`.

**Rozhraní:**
- **Produkuje:**
  - `SocialPostKind.achievement` (raw `"achievement"`, title „Úspěch“). Je v `supported`, takže se posílá v `X-Social-Kinds`.
  - `struct SocialAchievement: Codable, Equatable, Hashable { enum Source: String, Codable { case training, career, record }; var source: Source; var key: String; var title: String; var detail: String?; var value: String?; var date: String?; var careerId: String? }`.
  - `SocialPost.achievement: SocialAchievement?`.
  - `SocialDraft.achievement: SocialAchievement?`.
  - `SocialAPI.create` pošle pole `achievement` jako JSON objekt (JSON tělo) nebo JSON řetězec (multipart), stejně jako `match`.

- [ ] **Krok 1:** Napiš testy:
  - `achievementPostDecodes`: JSON příspěvku s `kind 'achievement'` a `achievement {source 'career', key, title, careerId}` se dekóduje. `post.achievement?.source == .career`.
  - `achievementDraftBody`: tělo požadavku pro draft s úspěchem obsahuje `achievement.key`. Použij existující pomocnou funkci pro tělo/pole jako u `match`.
  - `careerAchievementKeyOptional`: `CareerAchievement` se dekóduje s `key` i bez něj.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj.
- [ ] **Krok 4:** Spusť testy. Očekávání: PASS.
- [ ] **Krok 5:** Commit `Social: app model for achievement posts`.

### Task 4: App: osobní rekordy s datem

**Soubory:**
- Upravit `Dartiqo/Core/Game/PlayerStats.swift`.
- Test: `DartiqoTests/PlayerRecordsTests.swift` (nový).

**Rozhraní:**
- **Produkuje:**
  - `struct PlayerRecord: Equatable, Identifiable { let key: String; let title: String; let value: Double; let display: String; let icon: String; let date: Date?; var id: String { key } }`.
  - Klíče, názvy a ikony:

    | Klíč | Název | Ikona |
    |---|---|---|
    | `match-average` | „Průměr zápasu“ | `chart.line.uptrend.xyaxis` |
    | `best-visit` | „Nejlepší kolo“ | `flame.fill` |
    | `highest-checkout` | „Nejvyšší zavření“ | `flag.checkered` |
    | `leg-darts` | „Šipek na leg“ | `target` |

  - `PlayerStats.records: [PlayerRecord]`: jen rekordy s hodnotou. `display` je formát jako v `PlayerStatsView`: průměr `"%.1f"`, ostatní celé číslo.
  - `PlayerStats.make` si u každého rekordu pamatuje datum zápasu, kde vznikl (`completedAt ?? createdAt`). Při shodě hodnot zůstává dřívější.
  - `PlayerStatsView.recordItems` čte z `records`. Vzhled se nemění.

- [ ] **Krok 1:** Napiš testy nad dvěma ručně sestavenými zápasy (stávající testovací pomocníky pro `Match` najdi přes graf; nepoužívej mock služby):
  - `recordsCarryDate`: nejlepší kolo 140 ze zápasu B má datum B.
  - `recordTieKeepsEarlier`: stejná hodnota ve dvou zápasech nechá datum staršího.
  - `noRecordsForEmpty`: bez zápasů je `records` prázdné.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj.
- [ ] **Krok 4:** Spusť testy. Očekávání: PASS. Build bez chyb, sekce Rekordy vypadá stejně.
- [ ] **Krok 5:** Commit `Stats: personal records remember when they were set`.

### Task 5: App: karta úspěchu

**Soubory:**
- Vytvořit `Dartiqo/Features/Social/PostTypes/Achievement/SocialAchievementCard.swift`.
- Upravit:
  - `PostTypes/SocialPostTypes.swift` (`content(for:)` → `.achievement`),
  - `SocialProfileViews.swift` (dlaždice úspěchu v mřížce profilu),
  - `Design/Theme.swift` (nové pojmenované barvy).

**Rozhraní:**
- **Produkuje:** `struct SocialAchievementCard: View { let achievement: SocialAchievement }`.
- **Vzhled:**
  - Gradient podle zdroje: trénink = `Theme.positive`, kariéra = `Theme.brand` → zlatá, rekord = `Theme.sky`.
  - Chybějící odstíny přidej do `Theme` jako pojmenované barvy, např. `Theme.gold`.
  - Velká ikona: trénink = `TrainingAchievements.symbol(key)`, kariéra = `trophy.fill`, rekord = ikona z `PlayerRecord`.
  - Štítek zdroje: „Trénink“, „Kariéra“, „Osobní rekord“.
  - Pod ním velký `title`, potom `value` (velkým písmem, když je) a `detail`.
  - Datum je česky formátované a jen když existuje.
- **Animace:** jemný lesk přes kartu a několik částic. S `accessibilityReduceMotion` je karta statická.
- **Přístupnost:** souhrnný popisek „Úspěch: {title}, {value}“.
- **Dlaždice v profilu:** gradient se zdrojovou ikonou a názvem.

- [ ] **Krok 1:** Implementuj kartu, dlaždici a `#Preview`. Preview obsahuje tři zdroje a jeden rekord bez data, se skutečnými hodnotami z katalogu (žádné vymyšlené klíče).
- [ ] **Krok 2:** Build. Očekávání: bez chyb.
- [ ] **Krok 3:** Commit `Social: achievement card`.

### Task 6: App: formulář úspěchu a napojení do composeru

**Soubory:**
- Vytvořit:
  - `PostTypes/Achievement/SocialAchievementForm.swift`,
  - `PostTypes/Achievement/SocialAchievementPicker.swift`.
- Upravit:
  - `PostTypes/SocialPostTypes.swift` (`creatable`: „Úspěch“, „Pochlub se trofejí“, `trophy.fill`, nová barva z Tasku 5),
  - `Composer/SocialComposerView.swift` (všechny `switch` přes druh),
  - `Composer/SocialComposerAction` (`.achievement`),
  - `Composer/SocialDraftStore.swift` / obnova konceptu (formData = JSON `SocialAchievement`).
- Test: `DartiqoTests/SocialDraftStoreTests.swift` (`achievementDraftRoundTrip`).

**Rozhraní:**
- **Spotřebuje:**
  - `SocialAchievement` a `SocialDraft.achievement` (Task 3),
  - `PlayerStats.records` (Task 4),
  - `SocialAchievementCard` (Task 5),
  - `CareerAPI.achievements(_:)` s `key` (Task 3),
  - `TrainingAchievements`,
  - `store.data.achievementUnlocks`.
- **`SocialAchievementForm: SocialPostTypeForm`:**
  - `dockItems`: jedna položka `.achievement` („Úspěch“, `trophy.fill`).
  - `isValid` a `hasContent` platí, když `draft.achievement != nil`.
  - Placeholder: „Co k tomu řekneš?“.
  - Zobrazuje vybranou kartu s ✕, jinak dlaždici „Vybrat úspěch“.
- **Výběr** je sheet se třemi sekcemi:
  - **Trénink:**
    - odemčené úspěchy přihlášeného profilu, nejnovější první,
    - `date` = `unlockedAt` jako `YYYY-MM-DD`,
    - prázdný stav „Zatím žádné tréninkové úspěchy.“
  - **Kariéra:**
    - načte `CareerAPI.achievements(store.careerID)` jen když je `careerID` i účet,
    - přeskočí položky bez `key`,
    - `careerId` = `store.careerID`,
    - stavy:
      - načítání: ProgressView,
      - chyba: zpráva a „Zkusit znovu“,
      - prázdný stav: „V kariéře zatím nemáš úspěchy.“,
      - bez kariéry: „Kariéru jsi ještě nezačal.“
  - **Rekordy:**
    - `PlayerStats.make(matches: store.matches, playerID: profile.id, mode: .x01, range: nil).records`,
    - `value` = `display`,
    - `date` = datum rekordu, nebo `nil`.
- Klepnutí nastaví `draft.achievement`, zavře sheet a dá haptiku `.selection`.
- **Composer:**
  - titulek „Sdílet úspěch“,
  - odeslání posílá `achievement`,
  - optimistický post nese `achievement`,
  - `saveDraft` a obnova používají formData.
- Úprava příspěvku (fáze 1) ukáže kartu jen pro čtení.

- [ ] **Krok 1:** Napiš test `achievementDraftRoundTrip`: uložení a načtení konceptu s formData `SocialAchievement` vrátí stejnou hodnotu.
- [ ] **Krok 2:** Spusť test. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj formulář, výběr a napojení. Panel Přidat má teď 4 dlaždice.
- [ ] **Krok 4:** Spusť testy `SocialDraftStoreTests` a `SocialPostDecodeTests`. Očekávání: PASS. Build bez chyb.
- [ ] **Krok 5:** Ověř v simulátoru proti dev serveru `127.0.0.1:8099`:
  - sdílej jeden rekord a jeden tréninkový úspěch, pokud existuje,
  - kariérní úspěch, pokud má účet kariéru s úspěchy,
  - karta se ukáže ve feedu,
  - koncept s úspěchem se obnoví,
  - testovací příspěvky pak smaž (jen ty vytvořené).
- [ ] **Krok 6:** Commit `Social: share an achievement`.

### Task 7: App: nová karta zápasu

**Soubory:**
- Upravit:
  - `Dartiqo/Features/Social/SocialMatchCardView.swift`,
  - `SocialProfileViews.swift` (`matchTile`).

**Rozhraní:**
- Stejné `SocialMatchCardView(match: SocialMatchCard)`. Data se nemění.
- **Vzhled:**
  - Nahoře výsledek: jména a skóre (`scoreLabel`), vítěz zvýrazněný `Theme.brand` s trofejí. Pod tím `title`, `detail`, délka a datum.
  - Pod tím řada čtyř statistických dlaždic vítěze (u dvou hráčů dvě srovnané řady):
    - průměr na tři šipky (`average`, `"%.1f"`),
    - nejvyšší zavření (`highestCheckout`),
    - počet 180 (`oneEighties`),
    - úspěšnost zavírání (`checkoutRate`, „%“).
  - Chybějící hodnota se ukáže jako „–“.
  - U 3 a víc hráčů zůstane kompaktní tabulka.
- Animace záře respektuje „Omezit pohyb“.
- Přístupnostní souhrn zůstane.

- [ ] **Krok 1:** Implementuj. Přidej `#Preview` se skutečným tvarem karty (2 hráči; 3 hráči; zápas bez statistik).
- [ ] **Krok 2:** Build. Očekávání: bez chyb.
- [ ] **Krok 3:** V simulátoru zkontroluj existující zápasový příspěvek ve feedu a dlaždici v profilu.
- [ ] **Krok 4:** Commit `Social: new match card`.

### Task 8: App: „Sdílet“ na konci zápasu

**Soubory:**
- Upravit:
  - `Dartiqo/Features/Match/MatchView.swift` (`resultActions`, `localResultActions`),
  - `Composer/SocialComposerView.swift` (předvyplnění zápasu).

**Rozhraní:**
- **Spotřebuje:**
  - `SocialMatchCard(match:)`,
  - `SocialComposerView`,
  - nová karta zápasu (Task 7).
- **Produkuje:** `SocialComposerView(kind:draft:editing:match: SocialMatchCard? = nil, onPosted:)`.
  - S `match` startuje druh `.match` s vyplněným `draft.match` a bez otevírání výběru.
  - Publikum a komentáře se načtou z výchozích nastavení uživatele jako u nového příspěvku.
- **Konec zápasu:**
  - Nové tlačítko „Sdílet“ (`square.and.arrow.up`) ve stejném stylu skleněné kapsle jako „Odveta“ a „Domů“.
  - Lokálně jsou tři tlačítka v řadě. Online je „Sdílet“ vedle stávajícího tlačítka zpět.
  - Ukáže se jen přihlášenému (`DartiqoAccount.shared.user != nil`) a jen u zápasu s vítězem.
- Klepnutí otevře sheet s `NavigationStack { SocialComposerView(kind: .match, match: SocialMatchCard(match: game)) { _ in … } }`.
  - Po zveřejnění se sheet zavře s haptikou `.success`.
  - Obrazovka konce zápasu zůstane.
  - Feed si příspěvek načte při dalším otevření.
- Composer v sheetu nesmí zablokovat dokončení zápasu. `store.finish()`/„Domů“ fungují i po sdílení.

- [ ] **Krok 1:** Implementuj.
- [ ] **Krok 2:** Build. Očekávání: bez chyb.
- [ ] **Krok 3:** V simulátoru dohraj krátký lokální zápas (simulace hodu, pokud ji appka nabízí):
  - konec zápasu → „Sdílet“ → composer s kartou zápasu → zveřejnit,
  - příspěvek je ve feedu s novou kartou,
  - „Domů“ funguje.
  - Testovací příspěvek smaž.
  - Testovací zápas smaž lokálně i na serveru přes appku (Moje hry), pokud ho appka nahrála.
- [ ] **Krok 4:** Commit `Match: share the result to Social`.

### Task 9: Závěrečné ověření a merge

- [ ] **Krok 1:** Spusť backend `tests/social/run.php` a `tests/career/run.php`. Očekávání: 0 chyb.
- [ ] **Krok 2:** Spusť testy appky `SocialPostDecodeTests`, `SocialDraftStoreTests`, `SocialPostEditTests` a `PlayerRecordsTests`. Očekávání: PASS.
- [ ] **Krok 3:** Ověř `curl` s dočasným tokenem testovacího účtu (po testu ho smaž): úspěch bez hlavičky `X-Social-Kinds` přijde jako `text`, s hlavičkou jako `achievement`.
- [ ] **Krok 4:** Ověř, že v dev DB nezůstala testovací data (příspěvky, tokeny).
- [ ] **Krok 5:** Spusť `graphify update .`. Udělej fast-forward merge appky i backendu do `main` (při posunu nejdřív rebase). Push až se souhlasem uživatele.
