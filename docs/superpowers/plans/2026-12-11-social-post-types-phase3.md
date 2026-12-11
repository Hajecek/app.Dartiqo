# Social typy příspěvků, fáze 3 (Hlasování): implementační plán

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Cíl:** Společný základ hlasování a dva nové typy: **This or That** (`kind: this_or_that`) a **Kvíz** (`kind: quiz`). Anketa zůstane, jak je, jen přejde na společný základ.

**Architektura:**
- **Server:**
  - Všechny tři typy používají dnešní tabulky anket rozšířené o `mode`, `correct_option_id`, `explanation` a `media_id` u možnosti (migrace `0010`).
  - `QuizType` a `ThisOrThatType` jsou nové třídy v registru a sdílí s `PollType` ukládání, načítání i hlasování (`POST /posts/{id}/vote`).
  - Pravidla typu (jedna odpověď, změna hlasu, autor nehlasuje, skrytá správná odpověď) hlídá server.
- **Appka:**
  - `SocialPoll` dostane `mode`, `correctOptionId`, `explanation`, `resultsHidden` a fotku u možnosti.
  - Každý typ má vlastní kartu a formulář ve složce `PostTypes/<Typ>/`.
  - Hlasování jde přes stávající `SocialFeedModel.vote`.

**Technologie:** PHP 8 (PDO, MariaDB) s `tests/social/run.php`, SwiftUI pro iOS 27 a Swift Testing (`DartiqoTests`).

**Spec:** `docs/superpowers/specs/2026-12-11-social-post-types-design.md`. Týká se sekcí Návrh 1 („Hlasování“), Návrh 2 (vote, pravidla), Návrh 3 („Anketa“, „This or That“, „Kvíz“) a Fáze 3. Fáze 1 a 2 jsou hotové (`main`).

## Globální pravidla

**Repozitáře, build a testy:**
- **Backend:**
  - Worktree `/Applications/XAMPP/htdocs/dartiqo/.claude/worktrees/dartiqo-social`, větev `claude/dartiqo-social`.
  - Testy: `/Applications/XAMPP/xamppfiles/bin/php tests/social/run.php`.
  - Migrace se spouští přes `php scripts/social-migrate.php`.
- **App:**
  - Worktree `/Users/hajecek/Desktop/Apps/Dartiqo/.claude/worktrees/dartiqo-social-home-screen-cf6ca1`.
  - Build: `xcodebuild -project Dartiqo.xcodeproj -scheme Dartiqo -destination 'id=DB053693-2CCD-4278-B004-672790F8E07F' -derivedDataPath /private/tmp/claude-501/s/326150852198/scratchpad/dd build -quiet`.
  - Testy: totéž s `test -only-testing:DartiqoTests/<Suite>`.

**Pracovní postup:**
- Před čtením kódu se zeptej grafu (`graphify query`). Po změnách v appce spusť `graphify update .`. `graphify-out/` se necommituje.
- Commit končí řádkem `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- V simulátoru je přihlášený skutečný účet vlastníka (user 1). Pod ním se nic nezveřejňuje ani nehlasuje.

**UI:**
- Texty jsou česky a u každého typu na jednom místě.
- Barvy jen z `Theme`. Nové barvy se přidají jako pojmenované.
- Animace respektují „Omezit pohyb“.
- Interakce mají haptiku (výběr `.selection`, hlas `.success`, chyba `.error`).

**Hodnoty:**
- **This or That:**
  - otázka je `body` (povinná, 1–300 znaků),
  - přesně 2 možnosti, každá s textem 1–80 znaků a volitelnou fotkou,
  - jedna odpověď, hlas jde změnit,
  - délka volitelná z `[1, 6, 24, 72, 168]` h, výchozí bez konce.
- **Kvíz:**
  - otázka je `body` (1–300 znaků),
  - 2–4 odpovědi po 1–80 znacích, bez duplicit (porovnání bez ohledu na velikost písmen),
  - přesně jedna správná,
  - vysvětlení je volitelné, max 280 znaků,
  - jedna odpověď, hlas nejde změnit ani stáhnout,
  - délka volitelná z `[1, 6, 24, 72, 168]` h, výchozí bez konce.
- **Anketa:** beze změny (2–6 odpovědí, délka povinná z `[1, 6, 24, 72, 168]` h, volby `multiple`, `anonymous`, `changeable`).
- **Kvíz na serveru:**
  - `correctOptionId` a `explanation` jsou v odpovědi jen pro autora, pro hráče, který už hlasoval, a po konci hlasování.
  - Pro ostatní je `correctOptionId: null`, `explanation: null`, `resultsHidden: true` a `votes` každé možnosti je `0`. `voters` (počet hlasujících) je vidět vždy.
  - Autor ve vlastním kvízu nehlasuje: 422 „Ve vlastním kvízu nehlasuješ.“
- **Kompatibilita se starou appkou:**
  - Appka bez `this_or_that` v `X-Social-Kinds` dostane This or That jako `poll` (jen texty).
  - Appka bez `quiz` dostane zástupný text.
- **Úpravy:** u všech tří typů jde do prvního hlasu upravit otázku (`body`). Lokalita, publikum a komentáře jdou upravit vždy. Možnosti, správná odpověď, fotky a délka se po zveřejnění neupravují (stejně jako u ankety ve fázi 1).

## Review Focus

1. **Únik správné odpovědi kvízu** přes feed, detail, profil, odpověď na úpravu nebo hlasování ve starém klientu.
   - Server ji pošle jen autorovi, hráči, který hlasoval, nebo po konci.
   - Test: `quiz hides answer from feed, detail and edit` v Tasku 2.
2. **Kvíz bez konce** (`closes_at` NULL): hlasovat jde pořád a karta neukazuje „skončilo“ ani odpočet.
   - Test: `open-ended quiz accepts votes` v Tasku 1 a dekódování `closesAt: null` v Tasku 4.
3. **This or That s fotkou jen u jedné možnosti** se uloží i zobrazí. Druhá polovina karty má místo fotky barevnou plochu s textem.
   - Test: `this_or_that one photo` v Tasku 3 a náhled v Tasku 7.
4. **Optimistický hlas v kvízu** se nesmí tvářit jako správný, dokud nepřijde odpověď serveru.
   - Karta ukáže stav „Vyhodnocuji…“ a po chybě se vrátí do výběru.
   - Test: `quizPendingShowsNoVerdict` v Tasku 5.
5. **Starý koncept ankety** (formData bez nových polí) se dál načte.
   - Test: `legacyPollDraftDecodes` v Tasku 4.

---

## Výchozí stav (zjištěno v kódu)

### Backend

**Tabulky** (migrace `0004_polls.sql`; další volné číslo migrace je `0010`):
- `social_polls`: `post_id` PK, `multiple`, `anonymous`, `changeable`, `closes_at` NOT NULL, `voter_count`.
- `social_poll_options`: `id`, `post_id`, `position`, `label` VARCHAR(80), `vote_count`, unikátní `(post_id, position)`.
- `social_poll_votes`: PK `(option_id, user_id)`.

**PollType** (`app/Social/Types/PollType.php`):
- `validate` volá `SocialPayload::poll` (konstanty `POLL_*` v `SocialPayload.php:20-23`).
- `afterInsert` volá `repo->insertPoll` (`SocialRepository.php:111`).
- `present` volá statické `presentData(array $data)` a vrací `{options:[{id,label,votes}], voters, myVotes, multiple, anonymous, changeable, closesAt, closed}`.
- `editable` po prvním hlasu vrací jen `location`, `audience`, `comments`.

**Hlasování:**
- `SocialService::vote` (`SocialService.php:565-607`) hlídá viditelnost, konec, platné id, `multiple`, `changeable` a prázdný výběr.
- `SocialRepository::vote` (188-216) běží v transakci s `FOR UPDATE`.
- Seznam hlasujících: `pollVoters` (614-638).

**Načítání:**
- `SocialRepository::polls($ids, $viewerId)` (159-182) vrací `[postId => {poll, options, mine}]`.
- `SocialService::page()` ankety načítá jen pro řádky s `kind === 'poll'`.
- `edit()` (840) také.

**Média:**
- Média příspěvku zapisuje jen `PostType::fill/afterInsert`: `mediaMeta` a `$ctx->mediaTmp`, `$ctx->media->photo(...)`, `$ctx->mediaRows`, `repo->insertMedia`.
- Fotky se servírují přes `GET /posts/{id}/media/{position}`.
- `presentMedia()` (1163) z nich dělá `media[]` s `url`.

**Testy:** ankety jsou v `tests/social/run.php:296-344` a `722-744`, pomocník fotky je `$jpeg($w, $h)`.

### App

**Model** (`Data/Online/SocialAPI.swift`):
- `SocialPoll` (252-291) s `Option {id, label, votes}` a `apply(_:)` (optimistický hlas).
- `SocialPollDraft` (293-315).
- `createFields` posílá `poll` jako slovník a v multipartu ho `stringFields` zahodí.
- `vote(_:options:)` (843) a `pollVoters` (847).

**Hlasování v appce:**
- `SocialFeedModel.vote` (191-204) dělá optimistický hlas, pak volání serveru a při chybě vrácení.
- Kartu ankety kreslí `SocialPollView` (387 řádků), stav „měním hlas“ a „hlasující“ drží `SocialPostCard`.
- `SocialPostTypes.content(for:onDoubleTap:onVote:pollChanging:pollVoters:)` předává kartě callbacky.

**Composer a registr:**
- Formulář ankety je `PostTypes/Poll/SocialPollForm.swift` s průvodcem `SocialPollBuilder`.
- `SocialPostTypes.creatable` má 4 dlaždice a mřížka `SocialTypePickerSheet` má 2 sloupce.

**Fotky:**
- `SocialMediaPrep.photo(_:)` zmenší fotku na max 2048 px a uloží ji jako JPEG v kvalitě 0.85.
- `SocialPostMediaCarousel` načítá média s autorizací.

---

### Task 1: Server: společný základ hlasování (migrace, mode, otevřené hlasování)

**Soubory:**
- Vytvořit `database/social/migrations/0010_voting_modes.sql`.
- Upravit:
  - `app/Social/SocialRepository.php` (`insertPoll`, `polls`),
  - `app/Social/Types/PollType.php`,
  - `app/Social/SocialService.php` (`vote`, `page`, `edit`, `pollVoters`).
- Vytvořit `app/Social/Types/VotingType.php` (abstraktní základ).
- Testy: `tests/social/run.php`.

**Rozhraní:**
- **Migrace:**
  - `social_polls`:
    - přidat `mode ENUM('poll','this_or_that','quiz') NOT NULL DEFAULT 'poll'`,
    - přidat `correct_option_id BIGINT UNSIGNED NULL`,
    - přidat `explanation VARCHAR(280) NULL`,
    - změnit `closes_at` na `DATETIME NULL`.
  - `social_poll_options`: přidat `media_id BIGINT UNSIGNED NULL` s FK na `social_post_media(id)` `ON DELETE SET NULL`.
  - Stávající řádky zůstanou `mode = 'poll'`.
- `abstract class VotingType extends AbstractType` drží společné věci:
  - `afterInsert` zapíše anketu přes `repo->insertPoll($postId, array $poll)`.
  - `$poll` nese `mode`, `options` (seznam `['label' => string, 'media_position' => ?int]`), `hours` (`?int`, `null` = bez konce), `multiple`, `anonymous`, `changeable`, `correct` (`?int` index) a `explanation`.
  - `insertPoll` uloží `closes_at` (`NULL` pro `hours === null`), `correct_option_id` podle indexu `correct` a `media_id` podle `media_position` (id řádku `social_post_media` téhož příspěvku).
- `present` volá `presentPoll(array $data, PresentContext $ctx, array $row): array`.
  - Základ vrací dnešní tvar a navíc `mode` a `closesAt: null` + `closed: false` pro hlasování bez konce.
  - Možnosti mají navíc `photo: ?{url, width, height}` z média příspěvku podle `media_id`.
- `editable` má dnešní pravidlo ankety pro všechny tři typy.
- `PollType extends VotingType`. Ukládá `mode 'poll'`, chování se nemění.
- `SocialService`:
  - ankety se načítají pro `kind` ∈ `['poll', 'this_or_that', 'quiz']`, ve feedu, detailu, úpravě, hlasování i seznamu hlasujících,
  - `vote` při `closes_at === null` hlasování nikdy neuzavře,
  - nově volá hook typu `beforeVote(array $data, int $viewerId, int $authorId, array $chosen): void`. Výchozí nedělá nic, kvíz ho použije v Tasku 2.

- [ ] **Krok 1:** Napiš testy:
  - `migration adds voting modes`: sloupce `mode`, `correct_option_id`, `explanation`, `media_id` existují a `closes_at` je NULL-ovatelný.
  - `poll keeps working`: všechny dnešní testy anket projdou a nová anketa má `poll.mode === 'poll'`.
  - `open-ended quiz accepts votes`: anketě vynuluj `closes_at` (`UPDATE … SET closes_at = NULL`). Pak `vote` projde a `present` dá `closesAt === null` a `closed === false`.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj. Spusť migraci i na dev DB (`php scripts/social-migrate.php`).
- [ ] **Krok 4:** Spusť testy. Očekávání: 0 chyb.
- [ ] **Krok 5:** Commit `Social: shared voting base with modes and open-ended votes`.

### Task 2: Server: Kvíz

**Soubory:**
- Vytvořit `app/Social/Types/QuizType.php`.
- Upravit:
  - `SocialPostTypes.php` (registrace),
  - `SocialPayload.php` (`quiz()`).
- Testy: `tests/social/run.php`.

**Rozhraní:**
- **Vstup:** `quiz: { options: [string], correct: int (index), explanation?: string, hours?: int|null }`. Objekt nebo JSON řetězec.
- **Chyby (`InvalidArgumentException`, česky):**
  - „Napiš otázku kvízu.“
  - „Kvíz potřebuje 2 až 4 odpovědi.“
  - „Dvě odpovědi jsou stejné.“
  - „Označ správnou odpověď.“
  - „Vysvětlení je moc dlouhé.“
  - „Taková délka hlasování není.“
- `mode 'quiz'`, `multiple false`, `anonymous false`, `changeable false`.
- **`presentPoll`:**
  - `correctOptionId` a `explanation` jen pro autora (`$row['author_id'] === viewer`), pro hráče s neprázdným `mine` nebo po konci.
  - Jinak `null`, `resultsHidden: true` a `votes: 0` u všech možností.
  - Viditelný stav má `resultsHidden: false`.
- `beforeVote`:
  - autor → „Ve vlastním kvízu nehlasuješ.“,
  - víc než jedna odpověď → „Vyber jednu odpověď.“.
  - Stažení i změnu hlasu blokuje `changeable false`.
- `legacy()` vrací `null`.
- `vote` vrátí přepočítaný kvíz z pohledu hlasujícího, takže odpověď na hlas už obsahuje `correctOptionId` a `explanation`.
- `pollVoters` u kvízu: stejně jako anketa, jen když hráč už hlasoval nebo je autor. Jinak „Výsledky uvidíš po své odpovědi.“

- [ ] **Krok 1:** Napiš testy:
  - `quiz stored`: 3 odpovědi, `correct 1`, vysvětlení. Autor vidí `correctOptionId` = id druhé možnosti.
  - `quiz hides answer from feed, detail and edit`:
    - pro jiného diváka je `correctOptionId === null`, `explanation === null`, `resultsHidden === true` a všechna `votes === 0` ve feedu, v detailu příspěvku i v odpovědi `edit`,
    - v serializovaném JSON odpovědi feedu se nevyskytuje text vysvětlení.
  - `quiz vote reveals`: `vote` vrátí `correctOptionId` a `explanation`. Další načtení feedu tímto hráčem je ukazuje taky.
  - `quiz author cannot vote`: vyhodí výjimku se zprávou „Ve vlastním kvízu nehlasuješ.“
  - `quiz vote locked`: změna i stažení hlasu vyhodí výjimku.
  - `quiz shape`:
    - 1 odpověď, 5 odpovědí, duplicita, `correct` mimo rozsah, chybějící `correct` a vysvětlení s 281 znaky vyhodí výjimku,
    - `hours null` projde (bez konce), `hours 5` vyhodí výjimku.
  - `quiz closed reveals`: po vynuceném konci vidí odpověď i nehlasující.
  - `old client sees quiz as placeholder`.
  - `quiz voters hidden before answer`.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj.
- [ ] **Krok 4:** Spusť testy. Očekávání: 0 chyb.
- [ ] **Krok 5:** Commit `Social: quiz post type with server-hidden answer`.

### Task 3: Server: This or That s fotkami

**Soubory:**
- Vytvořit `app/Social/Types/ThisOrThatType.php`.
- Upravit:
  - `SocialPostTypes.php`,
  - `SocialPayload.php` (`thisOrThat()`).
- Testy: `tests/social/run.php`.

**Rozhraní:**
- **Vstup:**
  - `thisOrThat: { options: [{label: string}, {label: string}], hours?: int|null }`.
  - Fotky přicházejí jako `mediaMeta` = seznam `{type: 'photo', option: 0|1}` (max 1 na možnost) a soubory `media[]` ve stejném pořadí.
- **Chyby:**
  - „Napiš otázku.“
  - „This or That má přesně dvě možnosti.“
  - „Dvě možnosti jsou stejné.“
  - „Každá možnost potřebuje fotku jen jednu.“
  - „Taková délka hlasování není.“
- `fill` uloží fotky stejnou cestou jako `PostType::fill`: `$ctx->media->photo`, `$ctx->stored`, `$ctx->mediaRows` s `position` = index možnosti a `size_bytes`. Platí kvóty na příspěvek i den.
- `media_position` možnosti je index možnosti, pokud má fotku.
- `mode 'this_or_that'`, `multiple false`, `anonymous false`, `changeable true`.
- `legacy()` vrací `'poll'`. Stará appka dostane anketu se dvěma texty bez fotek.
- Video v `mediaMeta` → „Do This or That patří jen fotky.“

- [ ] **Krok 1:** Napiš testy:
  - `this_or_that two photos`: obě možnosti mají `photo.url` končící `/media/0` a `/media/1`, a rozměry.
  - `this_or_that one photo`: druhá možnost má `photo === null`.
  - `this_or_that no photos`.
  - `this_or_that vote and change`: hlas jde změnit.
  - `this_or_that shape`: 1 nebo 3 možnosti, prázdný popisek, duplicita, dvě fotky pro jednu možnost a video vyhodí výjimku.
  - `old client sees this_or_that as poll`: `kind === 'poll'` a 2 možnosti.
  - `this_or_that media served`: `mediaFile` vrátí soubor pro pozici 0.
  - `this_or_that cascade`: smazání příspěvku smaže možnosti i média.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj.
- [ ] **Krok 4:** Spusť testy. Očekávání: 0 chyb.
- [ ] **Krok 5:** Commit `Social: this or that post type with option photos`.

### Task 4: App: model hlasování

**Soubory:**
- Upravit `Dartiqo/Data/Online/SocialAPI.swift` a `Features/Social/Composer/SocialDraftStore.swift` (formData).
- Testy: `DartiqoTests/SocialPostDecodeTests.swift`, `DartiqoTests/SocialDraftStoreTests.swift`.

**Rozhraní:**
- `SocialPostKind.thisOrThat` (raw `"this_or_that"`, title „This or That“) a `.quiz` (raw `"quiz"`, title „Kvíz“). Oba jsou v `supported`. Neutrální větve ve všech úplných `switch`.
- `SocialPoll`:
  - `enum Mode: String { case poll, thisOrThat = "this_or_that", quiz }`, neznámá hodnota → `.poll`,
  - `var mode: Mode = .poll`,
  - `var closesAt: String?` (nově volitelné; `isOver` při `nil` = `closed`),
  - `var correctOptionId: Int?`,
  - `var explanation: String?`,
  - `var resultsHidden: Bool = false`,
  - `Option.photo: SocialPollPhoto?` (`url`, `width`, `height`).
  - Starší odpověď bez těchto klíčů se dekóduje.
- `SocialQuizDraft: Codable, Equatable`:
  - `options: [String] = ["", ""]`, `correct: Int?`, `explanation = ""`, `hours: Int? = nil`,
  - `static maxOptions = 4`, `static explanationLimit = 280`,
  - `isValid` podle Globálních pravidel.
- `SocialThisOrThatDraft: Codable, Equatable`:
  - `labels: [String] = ["", ""]`, `photos: [Data?] = [nil, nil]` (JPEG), `hours: Int? = nil`,
  - `isValid` = oba popisky 1–80 znaků a navzájem různé.
- `SocialDraft.quiz` a `SocialDraft.thisOrThat`.
- `createFields` posílá `quiz` a `thisOrThat` (JSON body i multipart).
  - Multipart posílá **`poll`, `quiz` i `thisOrThat` jako JSON řetězce**. Opravuje dnešní zahazování `poll` v multipartu.
  - Fotky This or That jdou jako `mediaMeta` `{type:'photo', option:i}` a `media[]` s vybranými fotkami.
- Koncept: `formData` nese JSON draftu typu. Fotky This or That se v konceptu ukládají jako soubory stejnou cestou jako média standardního příspěvku (`SocialSavedMedia`), ne jako Data v JSONu.
  - Pokud to cesta pro média konceptu neumí, ulož je do adresáře konceptu jako `option-0.jpg` / `option-1.jpg`.

- [ ] **Krok 1:** Napiš testy:
  - `quizDecodesHidden`: `resultsHidden true`, `correctOptionId nil`.
  - `quizDecodesRevealed`.
  - `openEndedPollDecodes`: `closesAt: null` → `isOver(now) == false`.
  - `thisOrThatPhotoDecodes`.
  - `unknownModeIsPoll`.
  - `legacyPollDraftDecodes`: JSON `SocialPollDraft` z fáze 1 se dekóduje.
  - `quizFieldsMultipart`: `createFields` pro kvíz obsahuje `quiz.correct`. Multipart pole `poll`/`quiz` je řetězec.
  - `thisOrThatMediaMeta`: jen druhá možnost s fotkou → `mediaMeta == [{type:"photo", option:1}]` a jeden soubor.
  - `thisOrThatDraftRoundTrip` (SocialDraftStoreTests): koncept s jednou fotkou se uloží a načte se stejnými bajty fotky.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj.
- [ ] **Krok 4:** Spusť testy. Očekávání: PASS a build bez chyb.
- [ ] **Krok 5:** Commit `Social: app model for quiz and this or that`.

### Task 5: App: karta kvízu

**Soubory:**
- Vytvořit `Features/Social/PostTypes/Quiz/SocialQuizCard.swift`.
- Upravit:
  - `PostTypes/SocialPostTypes.swift` (`content(for:…)` → `.quiz`),
  - `SocialProfileViews.swift` (dlaždice),
  - `Design/Theme.swift` (`Theme.quiz` a `Theme.negative`, pokud chybí).
- Test: `DartiqoTests/SocialQuizCardTests.swift`.

**Rozhraní:**
- `struct SocialQuizCard: View { let poll: SocialPoll; let isMine: Bool; let onVote: ([Int]) -> Void }`.
- **Stavy karty**, čisté funkce v `extension SocialPoll` (testovatelné):
  - `quizState(isMine:pending:) -> QuizState`, kde `enum QuizState { case answering, pending, revealed(correct: Int, mine: Int?), authorView(correct: Int) }`.
  - `communityCorrectShare: Double?` = hlasy správné / všichni hlasující.
- **Vzhled:**
  - **Odpovídání:** možnosti jako dlaždice, klepnutí hned hlasuje.
  - **Vyhodnocování** (po klepnutí do odpovědi serveru): vybraná dlaždice pulzuje a ostatní jsou ztlumené. Text „Vyhodnocuji…“.
  - **Odhaleno:**
    - správná odpověď zeleně (`Theme.positive`) s ✓, moje špatná červeně (`Theme.negative`) s ✕,
    - pod tím vysvětlení,
    - „X % komunity odpovědělo správně“ a pruhy rozložení odpovědí s procenty.
  - **Autor:** vidí správnou odpověď a rozložení, hlasovat nemůže. Text „Tvůj kvíz · N odpovědí“.
- Haptika: správná odpověď `.success`, špatná `.error`.
- Animace odhalení respektuje „Omezit pohyb“.
- Dlaždice v profilu: otázka a ikona kvízu.

- [ ] **Krok 1:** Napiš testy:
  - `quizPendingShowsNoVerdict`: `resultsHidden` + `pending true` → `.pending`.
  - `quizRevealedWrong`: `correct 2`, `myVotes [1]` → `.revealed(correct:2, mine:1)`.
  - `quizAuthorView`.
  - `communityShare`: 3 ze 4 → 0,75.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj kartu, dlaždici a `#Preview` (všechny 4 stavy).
- [ ] **Krok 4:** Spusť testy. Očekávání: PASS a build bez chyb.
- [ ] **Krok 5:** Commit `Social: quiz card`.

### Task 6: App: formulář kvízu

**Soubory:**
- Vytvořit `PostTypes/Quiz/SocialQuizForm.swift`.
- Upravit:
  - `PostTypes/SocialPostTypes.swift` (`creatable`: „Kvíz“, „Kdo ví správnou odpověď?“, `questionmark.bubble.fill`, `Theme.quiz`),
  - `Composer/SocialComposerView.swift` (všechny `switch` přes druh),
  - `SocialComposerAction` (`.quiz`).

**Rozhraní:**
- `SocialQuizForm: SocialPostTypeForm`:
  - otázka je text composeru, placeholder „Na co se zeptáš?“,
  - 2–4 pole odpovědí s tlačítkem „Přidat odpověď“ a odebráním,
  - u každé odpovědi kolečko „správná“, vybrat jde právě jedna,
  - pole „Vysvětlení (volitelné)“ s počítadlem 280,
  - délka: „Bez konce“ a hodnoty z `SocialPollDraft.durations`.
- `isValid` = neprázdná otázka a `quiz.isValid`. `hasContent` = `quiz != nil`.
- Titulek composeru „Nový kvíz“.
- Náhled ukáže kartu ve stavu autora.
- Haptika při volbě správné odpovědi.

- [ ] **Krok 1:** Implementuj. Panel Přidat má 5 dlaždic.
- [ ] **Krok 2:** Spusť `SocialDraftStoreTests` a `SocialPostDecodeTests`. Očekávání: PASS a build bez chyb.
- [ ] **Krok 3:** V simulátoru ověř formulář, náhled a koncept. Nic nezveřejňuj.
- [ ] **Krok 4:** Commit `Social: create a quiz`.

### Task 7: App: karta This or That

**Soubory:**
- Vytvořit `PostTypes/ThisOrThat/SocialThisOrThatCard.swift`.
- Upravit:
  - `SocialPostTypes.swift`,
  - `SocialProfileViews.swift`,
  - `Theme.swift` (`Theme.thisOrThat`).

**Rozhraní:**
- `struct SocialThisOrThatCard: View { let postID: String; let poll: SocialPoll; let onVote: ([Int]) -> Void }`.
- **Před hlasem:** dvě poloviny vedle sebe (50/50) a mezi nimi kolečko „VS“.
  - Každá polovina má fotku (načtenou s autorizací jako v `SocialPostMediaCarousel`), nebo barevnou plochu v `Theme.thisOrThat` / `Theme.sky`.
  - Text možnosti je dole přes ztmavení.
  - Klepnutí = hlas s haptikou `.success`.
- **Po hlasu nebo po konci:**
  - šířky polovin se animovaně změní podle procent (min 25 %, aby text zůstal čitelný),
  - vítězná polovina dostane žlutý (`Theme.brand`) okraj a procenta,
  - moje volba má ✓.
- Klepnutím na druhou polovinu hlas změním, pokud hlasování neskončilo.
- Pod kartou je „N hlasů“ a případně odpočet.
- Respektuje „Omezit pohyb“.
- Přístupnost: každá polovina je tlačítko „{label}, X procent“.
- Dlaždice v profilu: dvě poloviny zmenšeně.

- [ ] **Krok 1:** Implementuj kartu, dlaždici a `#Preview` (bez fotek, jedna fotka, po hlasu, remíza 50/50).
- [ ] **Krok 2:** Build. Očekávání: bez chyb.
- [ ] **Krok 3:** Commit `Social: this or that card`.

### Task 8: App: formulář This or That

**Soubory:**
- Vytvořit `PostTypes/ThisOrThat/SocialThisOrThatForm.swift`.
- Upravit:
  - `SocialPostTypes.swift` (`creatable`: „This or That“, „Vyber si jedno ze dvou“, `rectangle.split.2x1.fill`, `Theme.thisOrThat`),
  - `SocialComposerView.swift`,
  - `SocialComposerAction` (`.thisOrThat`).

**Rozhraní:**
- **Formulář:**
  - otázka je text composeru, placeholder „Co je lepší?“,
  - dvě karty vedle sebe s polem popisku (max 80 znaků) a tlačítkem „Přidat fotku“,
  - fotka se vybírá přes `PhotosPicker` (jen obrázky, jeden kus), zpracuje ji `SocialMediaPrep.photo` a dá se odebrat ✕,
  - délka: „Bez konce“ a hodnoty z `SocialPollDraft.durations`.
- `isValid` = neprázdná otázka a `thisOrThat.isValid`.
- Titulek „This or That“. Náhled ukáže kartu z Tasku 7 s lokálními fotkami.
- Panel Přidat má 6 dlaždic.

- [ ] **Krok 1:** Implementuj.
- [ ] **Krok 2:** Spusť testy z Tasku 4. Očekávání: PASS a build bez chyb.
- [ ] **Krok 3:** V simulátoru ověř formulář, výběr fotky, náhled a koncept s fotkou. Nic nezveřejňuj.
- [ ] **Krok 4:** Commit `Social: create a this or that`.

### Task 8b: App: Přidat otevře rovnou composer s výběrem typu dole

Požadavek uživatele (11. 12.): „při kliknutí na přidat se rovnou ukáže přidání a já si jen dole vyberu, co chci přidat“. Nahrazuje panel „Co přidáš?“ (mřížku typů).

**Soubory:**
- Upravit: `Features/Social/Composer/SocialDraftsSheet.swift` (`SocialComposeEntry`), `SocialComposerView.swift`.
- Odebrat: `PostTypes/SocialTypePickerSheet.swift` (pokud ho nic jiného nepoužívá).

**Rozhraní a chování:**
- Klepnutí na Přidat otevře composer hned jako „Příspěvek“ (`.post`).
- Dole nad dockem je vodorovný pruh typů z `SocialPostTypes.creatable` (ikona + název, barva typu; vybraný zvýrazněný, posun do strany když se nevejde). Klepnutí přepne typ: titulek, placeholder, formulář a dock se vymění animovaně (respektuje Omezit pohyb), haptika `.selection`.
- Text (otázka/popis) se při přepnutí zachová. Data formuláře ostatních typů se zachovají v rámci otevřeného composeru, odešle se jen aktivní typ.
- Pruh typů se ukazuje jen u nového příspěvku. Při úpravě příspěvku, otevření konceptu a sdílení zápasu/úspěchu z jiné obrazovky je typ pevný a pruh skrytý.
- Koncepty: v horní liště composeru tlačítko „Koncepty (N)“ (jen když N > 0) otevře `SocialDraftsSheet`; výběr konceptu ho otevře v composeru.

- [ ] **Krok 1:** Implementuj.
- [ ] **Krok 2:** Build a testy appky: PASS.
- [ ] **Krok 3:** V simulátoru ověř: Přidat → composer, přepínání všech typů, zachování textu, Koncepty. Nic nezveřejňuj.
- [ ] **Krok 4:** Commit `Social: compose opens directly with a type bar`.

### Task 9: Závěrečné ověření a merge

- [ ] **Krok 1:** Spusť backend `tests/social/run.php`. Očekávání: 0 chyb.
- [ ] **Krok 2:** Spusť testy appky `SocialPostDecodeTests`, `SocialDraftStoreTests`, `SocialPostEditTests`, `PlayerRecordsTests` a `SocialQuizCardTests`. Očekávání: PASS.
- [ ] **Krok 3:** `curl` s dočasným tokenem testovacího účtu (user 9) a druhým dočasným uživatelem z testovací DB, nebo dvěma tokeny dvou testovacích účtů, pokud existují. Jinak hlasování ověř jen testy.
  - Vytvoř kvíz a This or That s fotkou.
  - Kvíz bez hlavičky přijde jako zástupný text. This or That bez hlavičky přijde jako `poll`.
  - Autor kvízu nehlasuje.
  - Po testu smaž příspěvky, média i tokeny.
- [ ] **Krok 4:** Ověř, že v dev DB nezůstala testovací data.
- [ ] **Krok 5:** Spusť `graphify update .`. Udělej fast-forward merge (případně merge nového `main`) do `main` v obou repozitářích. Push až se souhlasem uživatele.
