# Social typy příspěvků, fáze 4 (Výzva a Hledám soupeře): implementační plán

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Cíl:** Dva nové typy příspěvků:
- **Výzva** (`kind: challenge`): výsledky se počítají ze zápasů na serveru.
- **Hledám soupeře** (`kind: find_opponent`): nabídky, přijetí soupeře a propojení s online lobby.

**Architektura:**
- **Server**
  - Nové tabulky jsou ve 4 tabulkách sociální DB, migrace `0011`.
  - `ChallengeType` a `FindOpponentType` se registrují do registru typů.
  - Výsledky výzev zapisuje server sám, když se zápas uloží:
    - lokální zápas při nahrání,
    - online zápas při dohrání.
  - Lokální zápas se před započtením zkontroluje (`MatchAudit`).
  - Appka žádné výsledky neposílá.
- **Appka**
  - Pro každý typ je jeden model, karta a formulář ve složce `PostTypes/<Typ>/`.
  - Akce (zapojit se, nabídnout se, přijmout…) jdou přes `SocialFeedModel` stejným vzorem jako hlas: `begin` → API → nahrazení příspěvku → `end`.
  - „Hrát“ u online soupeře založí soukromou lobby přes stávající online API. Kód lobby se uloží k příspěvku a soupeř se připojí kódem.

**Technologie:** PHP 8 (PDO, MariaDB) s testy `tests/social/run.php`. SwiftUI pro iOS 27 a Swift Testing (`DartiqoTests`).

**Spec:** `docs/superpowers/specs/2026-12-11-social-post-types-design.md`. Plán vychází z těchto částí: Návrh 1 (tabulky Výzvy a Hledání soupeře), Návrh 2 (API, pravidla, úpravy), Návrh 3 („Výzva“, „Hledání soupeře“) a Fáze 4. Fáze 1–3 jsou hotové v `main`.

## Globální pravidla

**Repozitáře, build a testy:**
- **Backend:**
  - Worktree: `/Applications/XAMPP/htdocs/dartiqo/.claude/worktrees/dartiqo-social`, větev `claude/dartiqo-social`.
  - Testy: `/Applications/XAMPP/xamppfiles/bin/php tests/social/run.php`, případně `tests/online/run.php`.
  - Migrace: `php scripts/social-migrate.php`.
- **App:**
  - Worktree: `/Users/hajecek/Desktop/Apps/Dartiqo/.claude/worktrees/dartiqo-social-home-screen-cf6ca1`.
  - Build: `xcodebuild -project Dartiqo.xcodeproj -scheme Dartiqo -destination 'id=DB053693-2CCD-4278-B004-672790F8E07F' -derivedDataPath /private/tmp/claude-501/s/326150852198/scratchpad/dd build -quiet`.
  - Testy: totéž s `test -only-testing:DartiqoTests/<Suite>`.

**Pracovní pravidla:**
- Před čtením kódu se zeptej grafu (`graphify query`).
- Po změnách v appce spusť `graphify update .`. `graphify-out/` se necommituje.
- Commit končí řádkem `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- V simulátoru je přihlášený skutečný účet vlastníka (user 1). Pod ním se nic nezveřejňuje, nikam se nehlásí a nezakládá se lobby.

**UI:**
- Texty jsou česky a u každého typu na jednom místě.
- Barvy jen z `Theme`. Nové barvy se přidávají jako pojmenované.
- Animace respektují „Omezit pohyb“.
- Haptika: výběr `.selection`, úspěšná akce `.success`, chyba `.error`.

**Výzva, hodnoty:**
- Název je `body`, 1–100 znaků. Popis je volitelný, max 500 znaků.
- Disciplíny (`discipline`):

  | Kód | Název | Hodnota hráče |
  |---|---|---|
  | `average` | „Nejvyšší průměr“ | max ze zápasů |
  | `oneEighties` | „Počet 180“ | součet |
  | `checkout` | „Nejvyšší zavření“ | max |
  | `legDarts` | „Nejméně šipek na leg“ | min |
  | `wins` | „Vyhrané zápasy“ | součet |

- Formát `leaderboard` (Žebříček) nebo `goal` (Cíl). Výchozí formát:
  - `leaderboard` pro `average`, `checkout` a `legDarts`,
  - `goal` pro `oneEighties` a `wins`.
- Rozsahy cíle:

  | Disciplína | Rozsah | Poznámka |
  |---|---|---|
  | `average` | 20–120 | jedno desetinné místo |
  | `oneEighties` | 1–500 | |
  | `checkout` | 2–170 | |
  | `legDarts` | 9–50 | cíl znamená „nejvýš tolik šipek“ |
  | `wins` | 1–200 | |

- **Termíny:**
  - `startsAt` je teď, nebo zvolené datum nejvýš 30 dní dopředu.
  - Délka `days` je jedna z `[1, 3, 7, 14, 30]`, takže `endsAt = startsAt + days`.
- **Které zápasy se počítají:**
  - Zápas je dohraný (`status = finished`) a `finished_at` je mezi `startsAt` a `endsAt`.
  - `finished_at` je zároveň po `joined_at` hráče. Zápasy z doby před zapojením se nepočítají.
  - `average`, `oneEighties`, `checkout`, `legDarts`: X01 se startem 501, hráč bez handicapu.
  - `wins`: libovolný režim, aspoň 2 hráči, žádný bot ani ghost, hráč má `result = won`.
  - Online zápasy server počítal sám, proto se jim věří.
  - Lokální zápas musí projít `MatchAudit`. Jinak se tiše nezapočítá.
  - Jeden zápas se do jedné výzvy započítá jen jednou, i když se nahraje znovu.
- **Pořadí v žebříčku:**
  - Řadí se podle hodnoty: u `legDarts` vzestupně, jinak sestupně.
  - Při shodě vyhrává dřívější `reached_at`, tedy čas, kdy hráč aktuální hodnoty dosáhl.
  - Hráči bez hodnoty jsou na konci bez pořadí.
- **Cíl:** `completed_at` se nastaví při prvním dosažení. U součtů je to součet ≥ cíl, u max hodnota ≥ cíl, u `legDarts` hodnota ≤ cíl.
- Po `endsAt` nejde se zapojit ani odejít. Výsledky jsou konečné a vítězi jsou první tři v žebříčku.

**Hledám soupeře, hodnoty:**
- Text (`body`) je volitelný, max 500 znaků.
- Herní režim:
  - `mode` ∈ `x01`, `cricket`, `aroundClock`, `countUp`.
  - U X01 je `startingScore` ∈ `[301, 501, 701]` a `outRule` ∈ `double`, `straight`, `master`.
  - `legsToWin` 1–15, `setsToWin` 1–11, `format` ∈ `firstTo`, `bestOf`.
- `online: Bool`. Online smí být jen `x01`.
- Úroveň `levelMin` a `levelMax` je volitelná, celé číslo 0–180, a musí platit min ≤ max.
- Termín `at` je datum a čas od teď (s tolerancí 5 min) nejvýš 60 dní dopředu.
- Místo je u offline hry lokalita příspěvku (volitelná).
- Stav `status` ∈ `open`, `agreed`, `closed` mění jen server.
- **Kdo co vidí:**
  - Soupeře a kód lobby vidí jen autor a přijatý soupeř. Ostatní vidí jen „Domluveno“.
  - Kód lobby platí 15 minut od uložení, stejně dlouho jako online lobby.

**Kompatibilita:**
- `legacy()` obou typů vrací `null`, takže stará appka dostane zástupný text.
- Nejdřív se nasazuje server s migrací `0011`, teprve potom appka.

**Úpravy:**
- **Výzva:**
  - Do prvního účastníka jdou upravit `body`, `location`, `audience` a `comments`.
  - Potom jen `location`, `audience` a `comments`.
  - Disciplína, cíl, termíny a popis se po zveřejnění neupravují, stejně jako možnosti hlasování ve fázi 3.
- **Hledám soupeře:**
  - Do první nabídky jdou upravit `body`, `location`, `audience` a `comments`.
  - Potom jen `body`, `location` a `comments`.

## Review Focus

1. **Podvržený lokální zápas se nezapočítá.** Jde o součet šipek ≠ skóre, nemožné skóre (179), rozbitý řetěz zbývajících bodů nebo zavření bez doublu při double outu. Test: `audit rejects forged visits` v Tasku 2.
2. **Zápas hraný před zapojením nebo mimo termín výzvy se nezapočítá.** Opakované nahrání stejného zápasu se nezapočítá dvakrát. Test: `challenge window and dedupe` v Tasku 2.
3. **Shoda v žebříčku:** vyhrává dřívější dosažení a `legDarts` se řadí vzestupně. Test: `leaderboard ties and order` v Tasku 2.
4. **Přijetí hráče, který mezitím nabídku stáhl, a dvojí přijetí** se odmítnou a nikoho nepřepíšou. Test: `accept withdrawn or twice` v Tasku 3.
5. **Chyba při zápisu výzvy nesmí shodit nahrání zápasu.** Test: `recorder failure keeps match upload` v Tasku 2.

---

## Výchozí stav (zjištěno v kódu)

### Backend

**Zápasy (hlavní DB):**
- Nahrání lokálního zápasu: `POST /api/v1/matches/{uuid}` → `MatchController::store` → `MatchPayload::parse` → `MatchStats::analyze` → `MatchRepository::save`.
- Tabulka `matches`:
  - identita a vlastník: `user_id`, `client_id` = UUID zápasu, `public_id`,
  - stav a druh: `status` (`finished`…), `kind` (`local` / `online`), `mode`, `result`, `finished_at`,
  - `log` (JSON).
- Statistiky hráče jsou v `log.players[i].stats`: `average`, `scores180`, `bestCheckout`, `bestLegDarts`. Nulové klíče chybí.
- Výsledek hráče je `log.players[i].result`. Přiřazení k účtu je `log.players[i].userId` a vlastník má `kind: owner`.
- Pravidla zápasu jsou v `log.config` (`mode`, `startingScore`, `outRule`, `entry`), handicap v `log.players[i].handicap`.
- Návštěvy jsou v `log.visits[]`: `{player, leg, darts:[labels], score, before, after, bust?, checkout?, enteredAsTotal?}`.
- **Online zápasy:**
  - `OnlineMatchRepository::mirror`/`upsertMirror` zapíše řádek pro každého hráče s `kind = online`.
  - Statistiky počítá server, takže jsou důvěryhodné.

**Online lobby:**
- `POST /api/v1/online-matches` vytvoří lobby. Vrací `match.id` a `match.code`, lobby žije 900 s.
- `POST /api/v1/online-matches/join {code}` připojí hráče kódem.
- Pozvánka vyžaduje přijaté přátelství, proto se nepoužívá.

**Sociální DB:**
- Registr typů je `app/Social/Types/SocialPostTypes.php::get`. `AbstractType` má háčky `validate`, `validateBody`, `fill`, `afterInsert`, `present`, `editable` a `legacy`.
- `PresentContext` dostává data po dávkách z `SocialService::page()` (vzor je `polls`). `edit()` a `vote()` si kontext stavějí samy.
- Přístup k hlavní DB je jen pro čtení, vzor je `SocialCareerAchievements(career_db())` předaný do `SocialService`.
- Další pomocné kusy:
  - záložky: `SocialRepository::setBookmark($postId, $userId, true)`,
  - kontroly viditelnosti: `visiblePost` a `inAudience`,
  - poslední migrace je `0010_voting_modes`.
- Testy mají hlavní testovací DB se schématem `matches` (`$main`), uživatele zakládá `$user(...)` a přátelství `friendships`.

### App

**Nahrávání zápasů:**
- `MatchSync` (`Data/Online/MatchSync.swift`) nahrává lokální zápasy.
- Online zápasy se nenahrávají, ty má server.
- Výsledky výzev počítá server, takže appka nic dalšího volat nemusí.

**Online lobby:**
- `OnlineSession` v `Features/Online/OnlineHomeView.swift` má `create(_ settings: OnlineLobbySettings)`, `join(code:)` a trasy `OnlineRoute.room(id)`.
- `OnlineHomeView` je `fullScreenCover` v `HomeView` a nemá vstup zvenku.
- `OnlineLobbySettings(config:isPublic:)` umí převést `GameConfig`.

**Registr typů a composer:**
- `SocialPostKind`, `supported`, `SocialPostTypes.creatable` a `content(for:…)`.
- `SocialPostTypeForm` a per-kind přepínače v `SocialComposerView`.
- `SocialDraft.activeOnly`, `formData` a `restoreForm` v `SocialDraftStore`.

**Karty a profil:**
- `SocialPostCard`: menu ⋯, `hasControls`, `bigText`.
- Dlaždice v `SocialProfileViews`.
- Vzor akce je `SocialFeedModel.vote` s `begin`/`end`/`update`/`replace`.
- Profil se otevírá přes `SocialHomeView.openProfile(_:)`.

**Pomocné kusy:**
- `SocialDurationPicker` a `SocialLocationPicker`.
- `GameMode`/`OutRule`/`MatchFormat` s českými `title` a `GameConfig.summary`.
- `DatePicker` se v appce zatím nepoužívá.

---

### Task 1: Server: Výzva, tabulky, vytvoření a zapojení

**Soubory:**
- Vytvořit `database/social/migrations/0011_challenges_opponents.sql`, `app/Social/Types/ChallengeType.php` a `app/Social/SocialChallenges.php` (repozitář výzev).
- Upravit:
  - `app/Social/Types/SocialPostTypes.php`,
  - `app/Social/SocialPayload.php` (`challenge()`),
  - `app/Social/Types/PresentContext.php`,
  - `app/Social/SocialService.php` (`page`, `edit`, nově `joinChallenge` a `leaveChallenge`),
  - `app/Http/Controllers/…/SocialController.php` a `routes/web.php`.
- Testy: `tests/social/run.php`.

**Rozhraní:**
- **Migrace `0011`:**
  - `social_challenges`: `post_id` PK s FK a CASCADE, `discipline` VARCHAR(16), `format` ENUM('leaderboard','goal'), `goal_value` DECIMAL(6,1) NULL, `description` VARCHAR(500) NULL, `starts_at`, `ends_at`, `participant_count` INT, `completed_count` INT.
  - `social_challenge_entries`: `post_id`, `user_id`, `joined_at`, `value` DECIMAL(8,2) NULL, `best_match_uuid` CHAR(36) NULL, `reached_at` DATETIME NULL, `completed_at` NULL, `updated_at`. PK je `(post_id, user_id)` a index `(user_id)`.
  - `social_challenge_matches`: `post_id`, `user_id`, `match_uuid` CHAR(36), `value` DECIMAL(8,2), `finished_at`. PK je `(post_id, user_id, match_uuid)`.
  - `social_opponent_responses`: `post_id`, `user_id`, `status` ENUM('offered','accepted','declined','withdrawn'), `created_at`, `updated_at`. PK je `(post_id, user_id)`. Tabulku používá Task 3.
- **Vstup:**
  - Podoba: `challenge: {discipline, format?, goal?, startsAt?, days, description?}`, jako objekt nebo JSON řetězec.
  - Chybové hlášky (`InvalidArgumentException`):
    - „Napiš název výzvy.“
    - „Název výzvy může mít nejvýše 100 znaků.“
    - „Taková disciplína ve výzvě není.“
    - „Takový formát výzvy není.“
    - „Zadej cíl výzvy.“
    - „Cíl je mimo povolený rozsah.“
    - „Výzva může začít nejpozději za 30 dní.“
    - „Taková délka výzvy není.“
    - „Popis může mít nejvýše 500 znaků.“
  - U formátu `leaderboard` se `goal` ignoruje a uloží se NULL.
- **`ChallengeType`:**
  - `afterInsert` založí řádek `social_challenges`.
  - `editable` se řídí Globálními pravidly.
  - `legacy()` vrací `null`.
  - `validateBody` hlídá 100 znaků.
- **`present`** vrací:
  - podobu `challenge: {discipline, format, goal, description, startsAt, endsAt, ended, participants, completed, joined, me, top}`,
  - `me: {value, rank, completedAt} | null` jen pro zapojeného diváka,
  - `top` jako max 3 položky `{rank, author, value}`, jen pro žebříček.
  - Časy jsou ve formátu `Y-m-d\TH:i:s\Z`.
- **Endpointy** (každý vrací `{ok, post}` s přepočítaným příspěvkem z pohledu diváka):
  - `POST /api/v1/social/posts/{id}/challenge/join`:
    - zapojit se smí jen ten, kdo příspěvek vidí (`visiblePost`), a jen před `endsAt`,
    - opakované volání nic nezmění,
    - `participant_count` se mění v transakci.
  - `POST /api/v1/social/posts/{id}/challenge/leave`:
    - jen před `endsAt`,
    - smaže záznam hráče i jeho zápasy,
    - upraví počty včetně `completed_count`.
  - Chyby: „Výzva už skončila.“ a „Tohle není výzva.“
- `SocialChallenges` je repozitář nad sociální DB:
  - `challenges(array $postIds, int $viewerId): array` vrací dávku pro `PresentContext`,
  - dále `join`, `leave` a `leaderboard(int $postId, int $limit)`, který řadí podle Globálních pravidel.

- [ ] **Krok 1:** Napiš testy:
  - `challenge stored`: autor vytvoří výzvu `average`/`leaderboard` na 7 dní a `present` vrátí správná pole.
  - `challenge shape`: tyto vstupy vyhodí uvedené hlášky:
    - prázdný a 101znakový název,
    - neznámá disciplína,
    - cíl mimo rozsah u každé disciplíny,
    - chybějící cíl u `goal`,
    - `days 5`,
    - start za 31 dní,
    - popis s 501 znaky.
  - `challenge join and leave`:
    - zapojení zvedne `participants` na 1 a `joined` na true, druhé zapojení nic nezmění,
    - odchod vrátí stav na 0,
    - hráč mimo publikum dostane `SocialNotFound`.
  - `challenge ended rejects join`: po vynuceném `ends_at` v minulosti zapojení vyhodí „Výzva už skončila.“
  - `challenge edit lock`: před účastníkem jde změnit `body`, po zapojení vyhodí změna `body` výjimku a `location` projde.
  - `old client sees challenge as placeholder`.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj. Migraci pusť i na dev DB a ověř, že příspěvky 4, 13, 17 a 18 zůstaly.
- [ ] **Krok 4:** Spusť testy. Očekávání: 0 chyb.
- [ ] **Krok 5:** Commit `Social: challenge post type, join and leave`.

### Task 2: Server: Výsledky výzev ze zápasů

**Soubory:**
- Vytvořit:
  - `app/Social/SocialMatchReader.php` (hlavní DB, jen čtení),
  - `app/Social/MatchAudit.php`,
  - `app/Social/ChallengeRecorder.php`.
- Upravit:
  - `app/Controllers/Api/MatchController.php` (`store`),
  - místo v `app/Repositories/OnlineMatchRepository.php`, kde se zapisuje dohraný online zápas,
  - `SocialChallenges.php` (zápis hodnot, žebříček),
  - `SocialService.php` (`challengeLeaderboard`),
  - controller a routes.
- Testy: `tests/social/run.php`.

**Rozhraní:**
- `SocialMatchReader::finished(int $userId, string $clientId): ?array` vrátí `{kind, finishedAt, log}`, jen pro `status = finished`.
- `MatchAudit::trusted(array $log, int $player): bool` pro lokální zápas. Návštěva hráče musí splnit:
  - `score` je v 0–180 a není nemožné: 163, 166, 169, 172, 173, 175, 176, 178, 179;
  - když návštěva nese šipky (ne `enteredAsTotal`), je jich nejvýš 3 a jejich součet = `score`;
  - bez bustu platí `after = before − score`, při bustu `after = before`;
  - `checkout` znamená `after = 0`, a při `outRule = double` je poslední šipka double nebo bull 50, pokud návštěva nese šipky;
  - první návštěva hráče v každém legu má `before = startingScore`;
  - u `wins` navíc: poslední návštěva zápasu je zavření vítěze.

  Režimy mimo X01 se kontrolují jen pro `wins` přes `result`.
- `ChallengeRecorder::recordMatch(int $userId, string $clientId): void`:
  - Najde aktivní výzvy, kterých se hráč účastní, kde `finished_at` patří do okna a je po `joined_at`.
  - Spočítá hodnotu zápasu podle disciplíny (Globální pravidla).
  - Zapíše `social_challenge_matches` s INSERT IGNORE, takže zápas se nepočítá dvakrát.
  - Přepočítá `value`, `reached_at` (jen když se hodnota zlepší), `best_match_uuid` a `completed_at`/`completed_count`.
  - Vše proběhne v transakci sociální DB.
  - Nesmí vyhodit chybu ven: chyby zaloguje přes `error_log`.
- Volá se:
  - v `MatchController::store` po úspěšném `save` dohraného lokálního zápasu pro vlastníka,
  - pro každého hráče dohraného online zápasu po zapsání jeho řádku.
- `GET /api/v1/social/posts/{id}/challenge/leaderboard`:
  - vrací `{ok, entries: [{rank, author, value, completedAt}], me}`, max 200 položek,
  - u cíle jsou nejdřív splnění podle `completedAt`, potom podle hodnoty,
  - smí ho číst jen ten, kdo příspěvek vidí.

- [ ] **Krok 1:** Napiš testy. Zápasy zakládej v `$main` jako řádky `matches` s ručně sestaveným `log`, nebo přes `MatchPayload::parse` + `MatchStats::analyze` + `MatchRepository::save`.
  - `audit rejects forged visits`: každá z těchto chyb zápas vyřadí, platný zápas projde:
    - součet šipek ≠ skóre,
    - skóre 179,
    - rozbitý řetěz,
    - zavření single při double outu,
    - špatný start legu.
  - `challenge records average`: dva zápasy s průměry 55,2 a 61,4 dají hodnotu 61,4.
  - `challenge records sums`: 180s 2 + 3 dá 5. Při cíli 5 se nastaví `completed_at` a `completed` = 1.
  - `challenge records legDarts min`: hodnota je minimum.
  - `challenge wins`: výhra proti botovi se nepočítá, výhra proti hostovi bez bota ano.
  - `challenge window and dedupe`: tyto zápasy se nepočítají:
    - zápas před zapojením,
    - zápas před `startsAt`,
    - zápas po `endsAt`,
    - opakované `recordMatch` téhož zápasu,
    - zápas 301 u `average`.
  - `online match counts without audit`.
  - `leaderboard ties and order`:
    - dva hráči se stejnou hodnotou: dřívější `reached_at` je výš,
    - `legDarts` se řadí vzestupně,
    - hráč bez hodnoty je na konci bez pořadí,
    - `top` v `present` má max 3 položky.
  - `recorder failure keeps match upload`: `ChallengeRecorder` nad nedostupnou nebo rozbitou sociální DB nevyhodí výjimku.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj. Spusť i `tests/online/run.php`, ten nesmí spadnout.
- [ ] **Krok 4:** Spusť testy. Očekávání: 0 chyb.
- [ ] **Krok 5:** Commit `Social: challenge results from uploaded and online matches`.

### Task 3: Server: Hledám soupeře

**Soubory:**
- Vytvořit `app/Social/Types/FindOpponentType.php` a `app/Social/SocialOpponents.php`.
- Upravit:
  - `SocialPostTypes.php`,
  - `SocialPayload.php` (`opponent()`),
  - `PresentContext.php`,
  - `SocialService.php`,
  - `SocialMatchReader.php` (`lobbyOf`),
  - controller a routes.
- Testy: `tests/social/run.php`.

**Rozhraní:**
- **Vstup** `opponent: {mode, startingScore?, outRule?, legsToWin, setsToWin, format, online, levelMin?, levelMax?, at}`. Stav se uloží do `payload`: `{…, status: 'open', opponentId: null, lobbyCode: null, lobbyAt: null}`.
- **Chybové hlášky:**
  - „Takový herní režim není.“
  - „Takové pravidlo zápasu není.“
  - „Online jde hrát jen X01.“
  - „Úroveň je mimo rozsah.“
  - „Zadej, kdy chceš hrát.“
  - „Termín může být nejvýš za 60 dní.“
  - „Text může mít nejvýše 500 znaků.“
- **`present`** vrací:
  - podobu `opponent: {mode, startingScore, outRule, legsToWin, setsToWin, format, online, levelMin, levelMax, at, status, offers, myStatus, applicants, opponent, lobbyCode}`,
  - `applicants` jen pro autora při `open`, jako `[{author, status}]`,
  - `opponent` jako `SocialAuthor` a `lobbyCode` jen pro autora a přijatého soupeře,
  - `lobbyCode` jen do `lobbyAt + 15 min`.
- **Endpointy** (každý vrací `{ok, post}`):
  - **`/opponent/offer`:** smí jen ne-autor, který příspěvek vidí, a jen při stavu `open`. Opakované volání nic nezmění.
  - **`/opponent/withdraw`:** jen vlastní `offered`, stav se změní na `withdrawn`. Přijatý soupeř stáhnout nemůže.
  - **`/opponent/accept/{publicId}`:**
    - smí jen autor, při stavu `open`, a hráč musí mít stav `offered`;
    - v transakci se `status` změní na `agreed` a uloží se `opponentId`;
    - ostatní nabídky dostanou `declined`;
    - soupeři se přidá záložka přes `setBookmark`.
  - **`/opponent/close`:** smí jen autor při `open`, stav se změní na `closed`.
  - **`/opponent/lobby {code}`:**
    - smí jen autor, při `agreed` a `online`;
    - `SocialMatchReader::lobbyOf(int $userId, string $code): bool` ověří v hlavní DB řádek `matches` s tímto `code`, `user_id = autor` a `status = lobby`;
    - uloží se `lobbyCode` a `lobbyAt`.
- **Chybové hlášky endpointů:**
  - „Nabídka už je uzavřená.“
  - „Na vlastní nabídku se nehlásíš.“
  - „Tenhle hráč se nenabídl.“
  - „Soupeře vybírá autor.“
  - „Taková lobby není.“
- `editable` se řídí Globálními pravidly. `legacy()` vrací `null`.

- [ ] **Krok 1:** Napiš testy:
  - `opponent stored`: offline 501 s úrovní 40–60 a lokalitou.
  - `opponent shape`: tyto vstupy vyhodí výjimku:
    - online cricket,
    - `startingScore 401`,
    - `levelMin > levelMax`,
    - termín za 61 dní,
    - termín v minulosti.
  - `opponent offer and withdraw`:
    - počty `offers` sedí a `myStatus` se mění,
    - autor se nabídnout nemůže,
    - hráč mimo publikum dostane `SocialNotFound`.
  - `opponent accept`:
    - stav je `agreed` a ostatní nabídky jsou `declined`,
    - soupeř má příspěvek v záložkách,
    - soupeře vidí autor i soupeř, třetí hráč ne.
  - `accept withdrawn or twice`:
    - přijetí hráče se stavem `withdrawn` vyhodí „Tenhle hráč se nenabídl.“,
    - druhé přijetí vyhodí „Nabídka už je uzavřená.“
  - `opponent lobby code`:
    - neexistující kód vyhodí výjimku,
    - platný řádek lobby autora projde,
    - kód vidí jen dva hráči a po 15 minutách (vynucené `lobbyAt`) zmizí.
  - `opponent close`.
  - `opponent edit lock`: po první nabídce neprojde `audience` a projde `body`.
  - `old client sees opponent as placeholder`.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj.
- [ ] **Krok 4:** Spusť testy. Očekávání: 0 chyb.
- [ ] **Krok 5:** Commit `Social: find opponent post type with offers and lobby code`.

### Task 4: App: model výzvy a soupeře

**Soubory:**
- Upravit:
  - `Data/Online/SocialAPI.swift`,
  - `Features/Social/Composer/SocialDraftStore.swift`,
  - všechny úplné `switch` přes druh příspěvku (neutrální větve).
- Testy: `DartiqoTests/SocialPostDecodeTests.swift`, `DartiqoTests/SocialDraftStoreTests.swift`.

**Rozhraní:**
- `SocialPostKind`:
  - `.challenge` (raw `"challenge"`, title „Výzva“),
  - `.findOpponent` (raw `"find_opponent"`, title „Hledám soupeře“),
  - oba jsou v `supported`.
- **Modely odpovědí:**
  - `SocialChallenge` (pole podle Tasku 1) s `enum Discipline: String { average, oneEighties, checkout, legDarts, wins }` a `title`/`unit`/`symbol`/`higherIsBetter`. Dále `enum Format { leaderboard, goal }` a `Entry {rank: Int?, author: SocialAuthor, value: Double?, completedAt: String?}`.
  - `SocialOpponentSearch` (pole podle Tasku 3) s `config: GameConfig` (převod pro `summary`) a `enum Status { open, agreed, closed }`.
  - `SocialPost.challenge` a `SocialPost.opponent` jsou `@LenientDecoded`.
- **Drafty:**
  - `SocialChallengeDraft: Codable, Equatable`:
    - `discipline = .average`, `format: Format?` (nil znamená výchozí podle disciplíny), `goal: Double?`, `startsAt: Date?` (nil znamená teď), `days = 7`, `description = ""`;
    - `isValid` podle Globálních pravidel.
  - `SocialOpponentDraft: Codable, Equatable`:
    - `mode = .x01`, `startingScore = 501`, `outRule = .double`, `legsToWin = 3`, `setsToWin = 1`, `format = .firstTo`, `online = false`, `levelMin: Int?`, `levelMax: Int?`, `at: Date` (výchozí dnes v 19:00, a pokud už je po 19:00, tak zítra v 19:00);
    - `isValid`.
- `SocialDraft.challenge` a `SocialDraft.opponent`, dále `activeOnly`, `formData` a `restoreForm`. `createFields` posílá `challenge` a `opponent`.
- **API metody** (`SocialAPI`, každá vrací `SocialPost`):
  - `joinChallenge(_:)`, `leaveChallenge(_:)`,
  - `offerOpponent(_:)`, `withdrawOpponent(_:)`, `acceptOpponent(_:publicId:)`, `closeOpponent(_:)`, `setOpponentLobby(_:code:)`.
  - Navíc `challengeLeaderboard(_:) -> SocialChallengeBoard`.

- [ ] **Krok 1:** Napiš testy:
  - `challengeDecodes` (žebříček s `top` a `me`),
  - `challengeGoalDecodes`,
  - `opponentDecodesAuthorView` (s `applicants`),
  - `opponentDecodesAgreed` (s `opponent` a `lobbyCode`),
  - `badChallengeDoesNotBreakFeed`,
  - `challengeDraftDefaults` (výchozí formát podle disciplíny),
  - `opponentDraftOnlineNeedsX01`,
  - `challengeDraftRoundTrip` a `opponentDraftRoundTrip` (koncept),
  - `activeOnlyDropsChallengeAndOpponent`,
  - `createFieldsChallenge`.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj.
- [ ] **Krok 4:** Spusť testy. Očekávání: PASS a build bez chyb.
- [ ] **Krok 5:** Commit `Social: app model for challenge and find opponent`.

### Task 5: App: karta výzvy a žebříček

**Soubory:**
- Vytvořit `PostTypes/Challenge/SocialChallengeCard.swift` a `PostTypes/Challenge/SocialChallengeBoardSheet.swift`.
- Upravit:
  - `SocialPostTypes.swift` (`content`),
  - `SocialPostCard.swift` (`hasControls`, ⋯ „Odejít z výzvy“ pro zapojeného před koncem),
  - `SocialFeedModel.swift` (`join`/`leave` se vzorem `begin`/`end`/`replace`),
  - `SocialHomeView.swift` a `SocialTagFeedView.swift` (zapojení callbacků),
  - `SocialProfileViews.swift` (dlaždice),
  - `Design/Theme.swift` (`Theme.challenge`).
- Test: `DartiqoTests/SocialChallengeCardTests.swift`.

**Rozhraní:**
- `SocialChallengeCard(post:challenge:onJoin: () async -> Void, onShowBoard: () -> Void)`.
- **Čisté funkce** v `extension SocialChallenge`:
  - `phase(now:) -> Phase { upcoming, running, ended }`,
  - `formatted(_ value: Double?) -> String`:
    - průměr na 1 desetinné místo,
    - ostatní celé číslo,
    - u `legDarts` přípona „šipek“;
  - `progress -> Double?`: u cíle `value/goal`, u `legDarts` 1 při splnění, jinak 0.
- **Karta:**
  - hlavička s ikonou disciplíny, názvem disciplíny a odpočtem („Začíná za…“ / „Končí za…“ / „Skončila“);
  - tlačítko „Zapojit se“ (haptika `.success`), po zapojení „Jsi ve výzvě“;
  - u žebříčku: top 3 (u skončené výzvy jako vítězové s 🥇🥈🥉) a řádek „Ty: #N · hodnota“;
  - u cíle: můj ukazatel průběhu a „X hráčů splnilo“;
  - „Celý žebříček“ otevře `SocialChallengeBoardSheet`, který má stavy načítání, prázdno a chyba se „Zkusit znovu“;
  - poznámka pod kartou: „Počítají se zápasy nahrané na Dartiqo po zapojení.“
- Klepnutí na hráče v žebříčku otevře jeho profil.

- [ ] **Krok 1:** Napiš testy:
  - `phaseFromDates`,
  - `formattedValues` (61,4 / 5 / „12 šipek“),
  - `goalProgress` (součet i `legDarts`).
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj kartu, sheet, dlaždici a `#Preview` pro stavy běžící, nezapojený, zapojený, cíl splněn a skončila s vítězi.
- [ ] **Krok 4:** Spusť testy. Očekávání: PASS a build bez chyb.
- [ ] **Krok 5:** Commit `Social: challenge card and leaderboard`.

### Task 6: App: formulář výzvy

**Soubory:**
- Vytvořit `PostTypes/Challenge/SocialChallengeForm.swift`.
- Upravit:
  - `SocialPostTypes.creatable`: „Výzva“, „Kdo dá víc?“, `flag.checkered`, `Theme.challenge`,
  - `SocialComposerView.swift` (všechny přepínače, limit 100),
  - `SocialComposerDock.swift` (`.challenge`).

**Rozhraní:**
- **Formulář:**
  - název je text composeru, placeholder „Jak se výzva jmenuje?“;
  - disciplína jako dlaždice s ikonou a názvem;
  - formát jako přepínač Žebříček/Cíl, s předvolbou podle disciplíny;
  - u cíle stepper s jednotkou a rozsahem z Globálních pravidel;
  - začátek jako „Teď“ nebo datum přes tmavý `DatePicker` (max 30 dní);
  - délka jako kapsle 1 den / 3 dny / 7 dní / 14 dní / 30 dní;
  - pole „Popis (volitelný)“ s počítadlem 500;
  - souhrn „Výzva poběží od … do …“.
- Titulek „Nová výzva“. Náhled ukáže kartu z Tasku 5 ve stavu běžící/nezapojený.

- [ ] **Krok 1:** Implementuj.
- [ ] **Krok 2:** Spusť testy z Tasků 4 a 5. Očekávání: PASS a build bez chyb.
- [ ] **Krok 3:** V simulátoru ověř formulář, náhled a koncept. Nic nezveřejňuj.
- [ ] **Krok 4:** Commit `Social: create a challenge`.

### Task 7: App: karta Hledám soupeře a online lobby

**Soubory:**
- Vytvořit `PostTypes/Opponent/SocialOpponentCard.swift` a `PostTypes/Opponent/SocialOpponentApplicantsSheet.swift`.
- Upravit:
  - `SocialPostTypes.swift`,
  - `SocialPostCard.swift` (`hasControls`, ⋯ „Uzavřít nabídku“ pro autora při `open`, „Stáhnout se“ pro `offered`),
  - `SocialFeedModel.swift` (`offer`/`withdraw`/`accept`/`close`/`setLobby`),
  - `SocialHomeView.swift` a `SocialTagFeedView.swift`,
  - `SocialProfileViews.swift` (dlaždice),
  - `Theme.swift` (`Theme.opponent`),
  - `Features/Online/OnlineHomeView.swift` (vstup zvenku),
  - místo, odkud se Social prezentuje (fullScreenCover s online lobby).

**Rozhraní:**
- **Karta:**
  - režim přes `GameConfig.summary`, odznak Online/Offline, termín („pátek 12. 12. v 19:00“), úroveň „průměr 40–60“ a lokalita;
  - při `open`:
    - ne-autor má „Beru“ s počtem zájemců, po nabídce „Nabídl ses · Stáhnout“;
    - autor má „Zájemci (N)“, což otevře sheet s profily a tlačítkem „Přijmout“ (potvrzení `.socialConfirm`);
  - při `agreed` vidí autor a soupeř „Domluveno: @autor × @soupeř“ s odkazy na profily, ostatní jen „Domluveno“;
  - při `closed` „Nabídka je uzavřená“.
- **Online při `agreed`:**
  - **Autor** má „Hrát“:
    1. `OnlineSession.create(OnlineLobbySettings(config:isPublic: false))`,
    2. `setOpponentLobby(code:)`,
    3. otevře online obrazovku v místnosti.
  - **Soupeř:**
    - když je `lobbyCode`, má „Připojit se“, což zavolá `join(code:)` a otevře místnost;
    - jinak text „Až autor založí hru, objeví se tu Připojit se.“
  - Chyby z lobby se ukážou ve feedu (`feed.error`).
  - `OnlineHomeView` dostane volitelný vstup `start: OnlineStart?` (`.room(id)` nebo `.join(code)`). Social ho prezentuje jako `fullScreenCover`.
- **Čistá funkce:** `SocialOpponentSearch.actions(isMine:) -> [Action]` ze stavu.

- [ ] **Krok 1:** Napiš testy (`DartiqoTests/SocialOpponentCardTests.swift`):
  - `actionsOpen` (autor: zájemci; ostatní: beru),
  - `actionsOffered`,
  - `actionsAgreedOnline` (autor: hrát; soupeř bez kódu: čekání; s kódem: připojit),
  - `actionsAgreedOffline`,
  - `actionsClosed`.
- [ ] **Krok 2:** Spusť testy. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj kartu, sheet, dlaždici, vstup do online a `#Preview` všech stavů.
- [ ] **Krok 4:** Spusť testy. Očekávání: PASS a build bez chyb. V simulátoru nezakládej lobby pod skutečným účtem.
- [ ] **Krok 5:** Commit `Social: find opponent card and online lobby link`.

### Task 8: App: formulář Hledám soupeře

**Soubory:**
- Vytvořit `PostTypes/Opponent/SocialOpponentForm.swift`.
- Upravit:
  - `SocialPostTypes.creatable`: „Hledám soupeře“, „Najdi si s kým hrát“, `person.2.fill`, `Theme.opponent`,
  - `SocialComposerView.swift` (limit 500, text nepovinný),
  - `SocialComposerDock.swift` (`.findOpponent`).

**Rozhraní:**
- **Formulář:**
  - placeholder textu je „Chceš k tomu něco napsat?“;
  - přepínač Online/Offline (online vynutí X01 a skryje ostatní režimy);
  - režim jako dlaždice `GameMode.allCases`, u X01 kapsle 301/501/701 a `OutRule`;
  - délka jako steppery „Legy“ a „Sety“ a přepínač First to/Best of;
  - úroveň jako volitelný rozsah průměru (dva steppery po 5, 0–180) s přepínačem „Jakákoli úroveň“;
  - termín jako tmavý `DatePicker` (datum a čas, max 60 dní);
  - u offline nápověda „Místo přidáš přes Lokalitu v liště“.
- Souhrn je `GameConfig.summary`. Titulek „Hledám soupeře“. Náhled ukáže kartu z Tasku 7 ve stavu `open` (pohled cizího hráče).

- [ ] **Krok 1:** Implementuj.
- [ ] **Krok 2:** Spusť testy z Tasků 4 a 7. Očekávání: PASS a build bez chyb.
- [ ] **Krok 3:** V simulátoru ověř formulář, přepnutí online/offline, náhled a koncept. Nic nezveřejňuj.
- [ ] **Krok 4:** Commit `Social: create a find opponent post`.

### Task 9: Závěrečné ověření a merge

- [ ] **Krok 1:** Spusť backend `tests/social/run.php`, `tests/career/run.php` a `tests/online/run.php`. Očekávání: 0 chyb.
- [ ] **Krok 2:** Spusť testy appky: všechny Social suity a `PlayerRecordsTests`. Očekávání: PASS.
- [ ] **Krok 3:** Proveď `curl` s dočasnými tokeny dvou testovacích účtů (user 9 a druhý testovací uživatel založený jen pro test, potom smazaný):
  - vytvoř výzvu a zapoj se,
  - nahraj platný a podvržený lokální zápas přes `/api/v1/matches/{uuid}` a ověř, že se počítá jen platný,
  - vytvoř hledání soupeře, nabídni se, přijmi a ověř záložku,
  - ověř, že stará appka dostane zástupný text.

  Po testu smaž příspěvky, zápasy, záložky, tokeny i testovacího uživatele.
- [ ] **Krok 4:** Ověř, že v dev DB nezůstala testovací data.
- [ ] **Krok 5:** Spusť `graphify update .` a udělej fast-forward merge do `main` v obou repozitářích. Push jen se souhlasem uživatele.
