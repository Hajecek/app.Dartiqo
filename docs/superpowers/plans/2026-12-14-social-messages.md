# Dartiqo Social: Zprávy – plán implementace

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Přímé zprávy 1:1 v Social se žádostmi o zprávu, psaní konkrétnímu hráči, Safety Shield, pushe a odznak.

**Architecture:** Backend (PHP) v `dartiqo_social` dostane tři tabulky a službu `App\Social\Messages\MessageService` za tenkým `SocialMessagesController`. Aplikace má API rozšíření `SocialAPI`, dva `@Observable` modely (seznam a chat s pollingem) a obrazovky ve `Features/Social/Messages/`, napojené do `SocialRootView`.

**Tech Stack:** PHP 8.2 / MariaDB (vlastní mini-framework, testy `check()` v `tests/social/run.php`). SwiftUI iOS 26, Swift Testing (`DartiqoTests`).

**Spec:** `docs/superpowers/specs/2026-12-14-social-messages-design.md`

## Global Constraints

- Backend se dělá ve worktree `/Applications/XAMPP/htdocs/dartiqo/.claude/worktrees/social-messages`, větev `claude/social-messages` z `main`. Nikdy ne v hlavním checkoutu XAMPP.
- PHP: `/Applications/XAMPP/xamppfiles/bin/php`. Testy: `php tests/social/run.php` (a `php tests/safety/run.php`) musí projít před i po změně.
- iOS build: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Dartiqo.xcodeproj -scheme Dartiqo -destination 'platform=iOS Simulator,name=iPhone 18 Pro'`. 6 testů (TrainingEngine, BotEngine, GameEngine) padá už na čistém základu, to není regrese.
- Veškeré texty pro uživatele jsou česky, komentáře v kódu také česky (styl repozitáře).
- Zpráva má 1–1000 znaků po oříznutí mezer. Rate limit je 30 zpráv za minutu a 20 nových žádostí za den. Po smazání žádosti platí 30denní pauza. Push jde nejvýš jednou na konverzaci za 10 s. Push u žádosti nenese text. V otevřeném chatu je polling 2 s, seznam se obnovuje každých 5 s. Stránky mají 30 konverzací a 50 zpráv.
- Hláška při čekající žádosti: „Počkej, až hráč žádost přijme.“
- Push typy: `social.message` (data `conversationId`) a `social.message_request`.
- Po změně kódu spustit `graphify update .` v repu aplikace.

## Review Focus

1. **Souběh dvou prvních zpráv:** A i B si napíšou současně a nikdy předtím si nepsali. Musí vzniknout jedna konverzace (unikátní `user_low, user_high`, `INSERT … ON DUPLICATE KEY`). Test v Task 1.
2. **Opakované odeslání stejné zprávy po výpadku sítě:** stejné `client_id` vrátí původní zprávu, nevznikne druhá a rate limit se nezvýší dvakrát. Test v Task 1 a Task 6.
3. **Blokace uprostřed konverzace:** po zablokování zmizí konverzace ze seznamu obou, odeslání selže a polling chatu dostane 404 (aplikace chat zavře s hláškou). Testy v Task 2 a Task 6.
4. **Polling nesmí chat rozhodit:** odpověď `after=` s už známými id nebo s mou zprávou, která se mezitím vrátila z `send`, se nesmí zobrazit dvakrát. Slučuje se podle `id` a `clientId`. Test v Task 6.
5. **Smazaná zpráva v náhledu seznamu:** když je poslední zpráva smazaná, řádek ukáže „Zpráva byla smazána“, ne prázdný text. Test v Task 2.

---

## Backend

### Task 1: Schéma, odesílání a pravidla „kdo komu smí psát“

**Files:**
- Create: `database/social/migrations/0019_messages.sql`
- Create: `app/Social/Messages/MessageRepository.php`, `app/Social/Messages/MessageService.php`, `app/Social/Messages/MessageRules.php`
- Test: `tests/social/run.php` (nová sekce `// Zprávy` před závěrečným výpisem)

**Interfaces:**
- Produces:
  - `MessageRules::canMessage(int $from, int $to): array{can: bool, reason: ?string, box: 'inbox'|'request'}`. `reason` je jedno z `self`, `blocked`, `private`, `unavailable`, `pending`, `declined`.
  - `MessageService::__construct(MessageRepository $repo, SocialPeople $people, ?SafetyShield $shield = null)`
  - `MessageService::send(int $from, string $toPublicId, string $clientId, string $body): array` vrátí `['conversation' => array, 'message' => array]` v tvaru API.
  - `MessageService::with(int $viewer, string $publicId): array{conversation: ?array, canMessage: bool, reason: ?string}`
  - Tvar zprávy v API: `{id: string(uuid), cursor: int, clientId: string, mine: bool, body: ?string, deleted: bool, createdAt: ISO8601 Z}`.
  - Tvar konverzace v API: `{id, other: SocialAuthor, state: 'request'|'active', box: 'inbox'|'requests', outgoingRequest: bool, last: ?message, unread: bool, muted: bool, otherLastReadCursor: ?int, updatedAt}`.

- [ ] **Step 1:** Založit backend worktree a ověřit základ: `git -C /Applications/XAMPP/htdocs/dartiqo worktree add .claude/worktrees/social-messages -b claude/social-messages main`. Do worktree zkopírovat `.env` z hlavního checkoutu a spustit `php tests/social/run.php`. Očekává se `… 0 chyb`.
- [ ] **Step 2:** Napsat migraci 0019 přesně podle sekce *Datový model* ve specu. Navíc:
  - `social_messages` má `UNIQUE (author_id, client_id)` a `KEY (conversation_id, id)`.
  - `social_conversations` má `UNIQUE (user_low, user_high)`.
  - `social_conversation_members` má `KEY (user_id, hidden)`.
- [ ] **Step 3:** Napsat padající testy do sekce `// Zprávy`, s uživateli `$anna`, `$ben`, `$cyril` (soukromá, kamarádka Anny) a `$dana`:
  ```php
  $msg = new MessageService(new MessageRepository($social), new SocialPeople($main));
  $r = $msg->send($ben, str_pad('dana', 24, '0'), 'c-1', '  Ahoj, zápas?  ');
  check('stranger lands in requests', $r['conversation']['state'] === 'request' && $r['message']['body'] === 'Ahoj, zápas?');
  check('same client_id idempotent', $msg->send($ben, str_pad('dana', 24, '0'), 'c-1', 'jiný')['message']['id'] === $r['message']['id']);
  check('second message before accept refused', throws(fn () => $msg->send($ben, str_pad('dana', 24, '0'), 'c-2', 'Haló?')));
  check('empty refused', throws(fn () => $msg->send($anna, str_pad('ben', 24, '0'), 'c-3', '   ')));
  check('1001 chars refused', throws(fn () => $msg->send($anna, str_pad('ben', 24, '0'), 'c-4', str_repeat('a', 1001))));
  check('self refused', throws(fn () => $msg->send($anna, str_pad('anna', 24, '0'), 'c-5', 'x')));
  check('private profile: stranger cannot', $msg->with($ben, str_pad('cyril', 24, '0'))['reason'] === 'private');
  check('private profile: friend can', $msg->send($anna, str_pad('cyril', 24, '0'), 'c-6', 'Ahoj')['conversation']['state'] === 'active');
  // Dana sleduje Annu → Anna jde Daně rovnou do inboxu
  check('followed by recipient goes to inbox', $msg->send($anna, str_pad('dana', 24, '0'), 'c-7', 'Gratuluju!')['conversation']['state'] === 'active');
  ```
  Přidat souběhový test: dvě různé instance `MessageService` pošlou A→B a B→A. Výsledek je `COUNT(*) = 1` v `social_conversations` pro tuto dvojici a konverzace je `active`, protože odpověď znamená přijetí.
- [ ] **Step 4:** Spustit `php tests/social/run.php`. Očekává se FAIL (třída neexistuje).
- [ ] **Step 5:** Implementovat repository, rules a `send` / `with`.
  - Pravidla „inbox, nebo žádost“: přítel (`friendIds`) nebo příjemce sleduje odesílatele (`social_follows` follower=příjemce, followee=odesílatel).
  - Kdo nesmí vidět příjemce (`!canSee`), dostane `private` (soukromý profil) nebo `unavailable` (neaktivní účet). Blokace oběma směry dává `blocked`.
  - Když příjemce pošle zprávu do čekající žádosti, mění se na `active`.
  - Při `send` se uloží `last_message_id/at` a odesílateli se nastaví `last_read_message_id` na jeho zprávu. U obou účastníků se zruší `hidden`.
- [ ] **Step 6:** Spustit testy. Očekává se `0 chyb`.
- [ ] **Step 7:** Commit `Social messages: schema, sending and who-can-message rules`.

### Task 2: Seznam, čtení, žádosti a mazání

**Files:**
- Modify: `app/Social/Messages/MessageService.php`, `MessageRepository.php`
- Test: `tests/social/run.php`

**Interfaces:**
- Consumes: Task 1.
- Produces:
  - `list(int $viewer, 'inbox'|'requests' $box, ?int $before): array{conversations: list, nextCursor: ?int, unread: int, requests: int}`, kde kurzor je `last_message_id`.
  - `messages(int $viewer, string $conversationUuid, ?int $after, ?int $before): array{conversation, messages: list, hasMore: bool}`. Při `after` vzestupně, jinak posledních 50. Neúčastník nebo blokace hodí `SocialNotFound`.
  - `unread(int $viewer): array{unread: int, requests: int}`
  - `markRead(int $viewer, string $uuid): void`, `accept(…)`, `decline(…)`, `hide(…)`, `setMuted(int, string, bool)`, `deleteMessage(int $viewer, string $messageUuid): void`.

- [ ] **Step 1:** Padající testy:
  - Dana má v `list(requests)` žádost od Bena a `requests === 1`. Ben ji vidí v `inbox` s `outgoingRequest === true`, `otherLastReadCursor === null` i poté, co Dana zavolá `markRead`.
  - Po `accept` je konverzace v Danině `inbox` a Ben může poslat druhou zprávu.
  - Po `decline` od Dany Benovi `send` hodí výjimku s textem „Počkej, až hráč žádost přijme.“. Po posunu `declined_at` o 31 dní zpět projde nová zpráva a Dana v `messages` vidí jen tu novou.
  - `hide` od Anny konverzaci s Danou z jejího seznamu odstraní. Nová zpráva od Dany ji vrátí a starší zprávy jsou skryté.
  - `deleteMessage` cizí zprávy hodí výjimku. Vlastní zprávu změní na `body === null && deleted === true` a náhled v seznamu je `last.deleted === true`.
  - `unread` počítá konverzace v inboxu s cizí zprávou novější než `last_read_message_id` a **nepočítá žádosti**.
  - Žádost Bena se po tom, co Dana začne Bena sledovat, při dalším `list` sama přesune do `inbox` (`state='active'`).
  - Po `BlockService::block($dana, benPublicId)` zmizí konverzace oběma ze seznamu a `messages` hodí `SocialNotFound`.
- [ ] **Step 2:** Spustit testy, očekává se FAIL.
- [ ] **Step 3:** Implementovat. `unread` se počítá dotazem nad members ⨝ conversations s `state='active'` a `last_message_id > last_read_message_id AND last author ≠ viewer`. Blokovaní (`BlockService::blockedBy`, `hiddenFor`) se vyfiltrují v SQL přes `NOT IN`.
- [ ] **Step 4:** Spustit testy, očekává se `0 chyb`.
- [ ] **Step 5:** Commit `Social messages: inbox, requests, read state and deletion`.

### Task 3: Safety Shield pro zprávy

**Files:**
- Create: `app/Safety/Adapters/MessageAdapter.php`
- Modify:
  - `app/Safety/SafetyShield.php`: registrace adaptéru a větev `'message'` v `assertCanPublish`.
  - `app/Safety/SafetySettings.php`: výchozí `rate_messages_per_minute => 30`, `rate_message_requests_per_day => 20`.
  - `app/Safety/Community/ReportService.php`: `TARGETS` dostane `'message'`.
  - `MessageService.php`
- Test: `tests/social/run.php`; v jeho bloku `$safetySettings->set` přidat oba nové klíče na `100000`. Konkrétní limity se testují zvlášť, s vlastní instancí nastavení.

**Interfaces:**
- Produces:
  - `MessageAdapter` (typ `message`): `snapshot` vrací text zprávy, `authorOf` autora, `describe` text a 5 předchozích zpráv konverzace jako `text` kontext. `apply` při veřejném stavu nic nemění, při neveřejném nastaví `deleted_at` a `moderation_state`.
  - `MessageService::send` volá:
    - `shield->assertCanPublish($from, 'message')`
    - při nové žádosti navíc `rates()->hit($from, 'message_request', …, 86400)`
    - `shield->filter()->check($body)`; při `action === 'reject'` hodí `ContentRejectedException`
    - **ne** `submit()` (žádný automatický sken)

- [ ] **Step 1:** Padající testy:
  - Zpráva se zakázaným slovem z testovacího lexikonu (stejné, jaké používá test komentářů) hodí `ContentRejectedException` a nic se neuloží.
  - Hráč s aktivním `publish_ban` hodí `RestrictedException`.
  - S `rate_message_requests_per_day = 2` třetí nová žádost hodí `RateLimitedException`.
  - Opakování se stejným `client_id` limit nezvýší (idempotence se kontroluje **před** `hit`).
  - `ReportService::report($dana, 'message', $uuid, 'spam', '')` projde. Nahlásit vlastní zprávu nejde.
- [ ] **Step 2:** Spustit testy, očekává se FAIL.
- [ ] **Step 3:** Implementovat.
- [ ] **Step 4:** Spustit `tests/social/run.php` i `tests/safety/run.php`, očekává se 0 chyb v obou.
- [ ] **Step 5:** Commit `Social messages: Safety Shield lexicon, limits and reports`.

### Task 4: Push, kontrolér a routy

**Files:**
- Modify: `app/Social/SocialPush.php`. Přidat `message(int $from, int $to, array $conversation, ?string $body, bool $request): void` a do `notify` volitelný `threadId`.
- Modify: `app/Services/PushService.php`. Když `data['threadId']` existuje, poslat `apns.payload.aps.thread-id`.
- Create: `app/Controllers/Api/SocialMessagesController.php`
- Modify: `routes/web.php`. Routy přesně podle sekce *API* ve specu, pod blokem `// Dartiqo Social`.
- Test: `tests/social/run.php`

**Interfaces:**
- Produces:
  - Push: titulek je jméno pisatele. Tělo je text zkrácený na 100 znaků, u žádosti „Chce ti poslat zprávu.“. Typ je `social.message` nebo `social.message_request`. Data jsou `{conversationId, threadId: conversationId, badge}`, kde `badge` = nepřečtená upozornění + `unread().unread`. Dedupe klíč `msg:<conversationUuid>` s oknem 10 s. Při `muted` příjemce se push nepošle.
  - JSON odpovědi `{ok: true, …}` s tvary z Task 1 a 2. Chyby jdou přes stejné `run()` jako v `SocialController` (zkopírovat mapování výjimek do sdíleného `protected` helperu v `ApiController`, nebo do private metody nového kontroléru).
  - Kontrolér volá `SocialPush::make()->message(...)` po úspěšném `send`. Konstrukce služby a pushe zůstává v kontroléru.

- [ ] **Step 1:** Padající testy:
  - Dvě zprávy do 10 s udělají jediný řádek `social_push_log` s klíčem `msg:<uuid>` a ve frontě `SocialPush` je jedna položka. Na frontu pro test přidat `SocialPush::pending(): array`.
  - Ztlumená konverzace nic nezařadí.
  - Push žádosti má tělo „Chce ti poslat zprávu.“.
- [ ] **Step 2:** Spustit testy, očekává se FAIL.
- [ ] **Step 3:** Implementovat push, kontrolér a routy.
- [ ] **Step 4:** Spustit testy, očekává se 0 chyb. Pak smoke test na dev serveru:
  ```bash
  cd /Applications/XAMPP/htdocs/dartiqo/.claude/worktrees/social-messages && /Applications/XAMPP/xamppfiles/bin/php -S 127.0.0.1:8099 index.php
  ```
  `curl -H "Authorization: Bearer <token z dev DB>" 127.0.0.1:8099/api/v1/social/messages/unread` má vrátit `{"ok":true,"unread":0,"requests":0}`.
- [ ] **Step 5:** Migraci spustit nad dev DB: `php scripts/social-migrate.php`.
- [ ] **Step 6:** Commit `Social messages: push, controller and routes`.

## Aplikace

### Task 5: Modely a API klient

**Files:**
- Create: `Dartiqo/Data/Online/SocialMessagesAPI.swift`
- Test: `DartiqoTests/SocialMessagesTests.swift`

**Interfaces:**
- Produces:
  - `struct SocialMessage: Decodable, Identifiable, Equatable { id: String; cursor: Int; clientId: String; mine: Bool; body: String?; deleted: Bool; createdAt: String }`
  - `struct SocialConversation: Decodable, Identifiable, Equatable { id: String; other: SocialAuthor; state: State; box: Box; outgoingRequest: Bool; last: SocialMessage?; unread: Bool; muted: Bool; otherLastReadCursor: Int?; updatedAt: String }`. `enum State: String { case request, active }`, `enum Box: String { case inbox, requests }`. Neznámá hodnota se dekóduje jako `.active` / `.inbox`.
  - `extension SocialAPI`:
    - `conversations(box:before:) -> ConversationsPage {conversations, nextCursor, unread, requests}`
    - `messageUnread() -> MessageCounts {unread, requests}`
    - `conversation(with publicId:) -> WithResult {conversation?, canMessage, reason?}`
    - `messages(_ id:, after: Int?, before: Int?) -> MessagesPage {conversation, messages, hasMore}`
    - `sendMessage(to publicId:, clientId:, body:) -> SendResult {conversation, message}`
    - `markRead(_:)`, `accept(_:)`, `decline(_:)`, `hideConversation(_:)`, `setMuted(_:on:)`, `deleteMessage(_:)`
  - `SafetyReportTarget.message(String)` a větev v `SafetyAPI.report` přes `reportBody("message", id, …)`.

- [ ] **Step 1:** Padající Swift Testing testy:
  - Dekódování stránky konverzací se smazanou poslední zprávou (`body: null, deleted: true`).
  - Dekódování neznámého `state: "archived"` jako `.active`.
  - `SafetyAPI.reportBody("message", "m1", .spam, nil)["targetType"] as? String == "message"`.
- [ ] **Step 2:** Spustit `xcodebuild test … -only-testing:DartiqoTests/SocialMessagesTests`. Očekává se FAIL (kompilace).
- [ ] **Step 3:** Implementovat.
- [ ] **Step 4:** Spustit znovu, očekává se PASS.
- [ ] **Step 5:** Commit `Social messages: API client and models`.

### Task 6: Modely obrazovek (seznam a chat)

**Files:**
- Create: `Dartiqo/Features/Social/Messages/SocialMessagesModel.swift`, `Dartiqo/Features/Social/Messages/SocialChatModel.swift`
- Test: `DartiqoTests/SocialMessagesTests.swift`

**Interfaces:**
- Consumes: Task 5.
- Produces:
  - `@MainActor @Observable final class SocialMessagesModel`:
    - `static let shared`
    - `inbox: [SocialConversation]`, `requests: [SocialConversation]`, `unread: Int`, `requestCount: Int`
    - `reload()`, `loadMore(box:)`, `refreshCounts()`, `remove(_ id: String)`
    - `openChat: String?` (cíl z pushe, `publicId` nebo `conversationId`), `openRequest: Int`
    - `setUnread` volá společnou funkci `SocialBadge.update()`, která nastaví ikonu aplikace na `SocialNotificationsModel.shared.unread + unread`. `SocialNotificationsModel.setUnread` se upraví tak, aby volal totéž.
  - `@MainActor @Observable final class SocialChatModel`:
    - `init(other: SocialAuthor, conversationId: String?, api: SocialAPI?)`
    - `messages: [ChatItem]`, kde `struct ChatItem { message: SocialMessage; status: .sending | .sent | .failed }`
    - `canMessage`, `blockReason: String?`, `closedReason: String?` (404 z pollingu, „Konverzace už není dostupná.“)
    - `load()`, `poll()`, `loadOlder()`, `send(_ text: String)`, `retry(_ clientId: String)`, `delete(_ id: String)`
    - `static func merge(_ current: [ChatItem], _ incoming: [SocialMessage]) -> [ChatItem]` slučuje podle `id`, a pokud `id` ještě není, podle `clientId`. Řadí se podle `cursor`, odesílané zprávy jsou na konci.
    - `pollingTask` s intervalem 2 s, startuje `start()`, končí `stop()`.

- [ ] **Step 1:** Padající testy `merge`:
  - Duplicitní id se nezdvojí.
  - Odesílaná zpráva s `clientId` "c1" se nahradí serverovou se stejným `clientId` a status je `.sent`.
  - Starší dávka (`before`) se zařadí na začátek.
  - Selhaná zpráva zůstane na konci se statusem `.failed`.
- [ ] **Step 2:** Spustit, očekává se FAIL.
- [ ] **Step 3:** Implementovat oba modely.
  - Chyba 422 se serverovou `message` se ukáže pod polem a zpráva zůstane `.failed`.
  - Polling po `scenePhase != .active` neběží (zastaví ho view).
- [ ] **Step 4:** Spustit, očekává se PASS.
- [ ] **Step 5:** Commit `Social messages: inbox and chat models`.

### Task 7: Obrazovky a napojení do Social

**Files:**
- Create:
  - `Dartiqo/Features/Social/Messages/SocialMessagesView.swift`: seznam, přepínač Konverzace/Žádosti, prázdný stav, tlačítko nové zprávy.
  - `Dartiqo/Features/Social/Messages/SocialChatView.swift`: bubliny, oddělovače, pole, menu ⋯ (Ztlumit/Zrušit ztlumení, Nahlásit, Zablokovat, Smazat konverzaci), kontextové menu zpráv (Kopírovat, Smazat u mé, Nahlásit u cizí), „Přečteno“ jen pod poslední mou zprávou s `cursor <= otherLastReadCursor`, lišta žádosti Přijmout/Smazat/Zablokovat.
  - `Dartiqo/Features/Social/Messages/SocialNewMessageView.swift`: vyhledávání přes `searchUsers`, nahoře sledovaní přes `followList(of: me, followers: false)`.
- Modify: `Dartiqo/Features/Social/SocialHomeView.swift`
  - `SocialRootView.stack(.messages)` vrací `NavigationStack { SocialMessagesView() }`.
  - Tab Zprávy dostane `.badge(SocialMessagesModel.shared.unread)`.
  - Při `openRequest` se přepne `tab = .messages`.

**Interfaces:**
- Consumes: Task 6. `SafetyReportSheet(target: .message(id))`, `SafetyReportSheet(target: .profile(publicId))`, blokování přes existující Safety API (stejné volání jako menu ⋯ profilu v `SocialHomeView`).
- Produces: `SocialChatView(other: SocialAuthor, conversationId: String?)` jako cíl navigace, použije se v Task 8.

- [ ] **Step 1:** Implementovat obrazovky podle sekcí 4 a 5 specu.
  - Řádek: fotka, jméno, náhled „Ty: …“ nebo „Zpráva byla smazána“, čas přes stávající relativní formátovač, tučné písmo a tečka `Theme.brand` u nepřečtené.
  - Odchozí žádost má pod jménem „Žádost odeslána“.
- [ ] **Step 2:** Build. Očekává se `** BUILD SUCCEEDED **`.
- [ ] **Step 3:** Ručně v simulátoru proti dev serveru z Task 4 (`SIMCTL_CHILD_DARTIQO_SOCIAL_SERVER=http://127.0.0.1:8099`) se dvěma účty ověřit:
  - Zpráva cizímu skončí v Žádostech.
  - Přijetí žádosti funguje.
  - Odpověď dorazí do 2 s.
  - Smazání zprávy funguje.
  - Blokace funguje.
  - Prázdný stav se ukazuje.
- [ ] **Step 4:** Commit `Social messages: inbox, chat and new message screens`.

### Task 8: Profil, pushe a odznak

**Files:**
- Modify: `Dartiqo/Features/Social/SocialProfileViews.swift`. Vedle `SocialFollowPill` přidat `SocialMessagePill(profile:)`. Ukáže se jen u cizího profilu, který není `private` (pro diváka). Klepnutí otevře `SocialChatView(other:, conversationId: nil)`. Chat si sám zavolá `conversation(with:)` a při `canMessage == false` místo pole ukáže důvod.
- Modify: `Dartiqo/App/DartiqoApp.swift`. `handlePush` dostane celý `userInfo`. `social.message*` při otevření nastaví `store.section = .home`, `SocialMessagesModel.shared.openChat = conversationId` a `openRequest += 1`. Pokaždé navíc zavolá `refreshCounts()`.
- Modify: `Dartiqo/App/RootView.swift`. Na `SocialMessagesModel.shared.openRequest` otevře Social (stejně jako dnes u upozornění).
- Modify: `Dartiqo/Data/Online/PushRegistrar.swift`. Ve `willPresent` pro `social.message` s `conversationId == SocialChatModel.visibleConversationId` (static, nastavuje `SocialChatView.onAppear/onDisappear`) vrátit `[]`, jinak jako dnes.

- [ ] **Step 1:** Implementovat.
- [ ] **Step 2:** Build a celé `DartiqoTests`. Očekává se PASS kromě 6 známých selhání.
- [ ] **Step 3:** Ručně ověřit:
  - Tlačítko „Zpráva“ na cizím profilu otevře chat.
  - Na soukromém profilu cizího hráče tlačítko chybí.
  - Odznak na záložce i na ikoně odpovídá nepřečteným konverzacím.
  - Klepnutí na push otevře konverzaci. Na zařízení s FCM; v simulátoru přes `xcrun simctl push` s payloadem `{"type":"social.message","conversationId":"…"}`.
- [ ] **Step 4:** `graphify update .` a commit `Social messages: profile button, push routing and badge`.

### Task 9: Dokončení

- [ ] **Step 1:** Spustit znovu `php tests/social/run.php`, `php tests/safety/run.php` a iOS testy, výstupy zapsat do shrnutí.
- [ ] **Step 2:** Zeptat se uživatele na merge do `main`. Podle paměti se mergeuje přímo bez PR v obou repech, a před pushem a před spuštěním migrace v XAMPP checkoutu je potřeba se zeptat. XAMPP checkout má necommitnutou práci, merge do něj jen se zachováním té práce (jako u Career).
