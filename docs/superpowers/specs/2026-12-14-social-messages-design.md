# Dartiqo Social: Zprávy (návrh)

Datum: 2026-12-14. Týká se dvou repozitářů:

- **App:** Dartiqo (SwiftUI), větev `claude/messages-send-users-bc69c6`. Nová podsložka `Dartiqo/Features/Social/Messages/`, nový API klient `Dartiqo/Data/Online/SocialMessagesAPI.swift`. Záložka `SocialTab.messages` v `SocialHomeView.swift` je zatím prázdná kostra.
- **Backend:** PHP 8.2 / MariaDB, `/Applications/XAMPP/htdocs/dartiqo`. Práce v novém worktree `.claude/worktrees/social-messages`, protože v hlavním checkoutu bývá rozdělaná práce jiných sessions. Kód půjde do `app/Social/Messages/*`, nového `app/Controllers/Api/SocialMessagesController.php`, rout v `routes/` a migrace `database/social/migrations/0019_messages.sql`. Databáze `dartiqo_social`, testy `php tests/social/run.php`.

Poznámky „(moje rozhodnutí)“ označují věci, které uživatel přímo neurčil a rozhodl jsem je já. Dají se změnit.

## Záměr

Záložka **Zprávy** v Social má opravdu fungovat. Hráč má mít možnost **napsat konkrétnímu člověku**, ne jen reagovat na příspěvky. Podle podtitulku záložky jde hlavně o **domluvení zápasu a gratulaci po výhře**, a to i s hráči, které člověk zatím nezná (najde je třeba v záložce „Hráči“).

## Co určil uživatel

1. Zprávy budou skutečné: seznam konverzací a chat 1:1 s konkrétním hráčem.
2. Psát půjde i cizím lidem, ale přes **žádosti o zprávu**.
3. Technická cesta **A**: vlastní backend v `dartiqo_social`, v otevřeném chatu polling, mimo aplikaci push přes existující `SocialPush`.
4. Hráčům se soukromým profilem smí psát jen přátelé.
5. Rozsah první verze podle návrhu: text, žádosti, „Napsat zprávu“ z profilu i ze záložky, nahlášení, blokování, lexikon, push a odznak. Fotky, pozvánky na zápas a reakce na zprávy přijdou později.

## Cíle

### 1. Konverzace 1:1
- Mezi dvěma hráči existuje nejvýš jedna konverzace. Server ji pozná podle seřazené dvojice `(user_low, user_high)`.
- Zpráva obsahuje jen text: 1–1000 znaků, ořízne se o mezery, prázdnou zprávu server odmítne (moje rozhodnutí).
- Klient při odeslání vygeneruje `client_id` (UUID). Opakované odeslání se stejným `client_id` nevytvoří duplikát, takže jde bezpečně zkusit znovu, když vypadne síť.
- Odesílatel vidí stav zprávy: odesílá se → odesláno → přečteno. „Přečteno“ se ukazuje jen u poslední mé zprávy, kterou druhý viděl (moje rozhodnutí).
- Vlastní zprávu jde **smazat pro oba**. Na jejím místě zůstane „Zpráva byla smazána“ (moje rozhodnutí). Upravovat zprávy nejde.
- Konverzaci jde **smazat u sebe**: skryje se mi, a pokud druhý napíše znovu, objeví se zase, jen se starší historií skrytou (`cleared_at` u účastníka). Druhého hráče se to nedotkne.

### 2. Žádosti o zprávu
- Pisatel vidí svou čekající žádost v seznamu **Konverzace** (ne v Žádostech, ty jsou jen příchozí). Pod jménem má „Žádost odeslána“ (moje rozhodnutí).
- **Kdo jde rovnou do konverzací:** přátelé (`SocialPeople::friendIds`) a lidé, které příjemce sleduje (`social_follows`). Ostatní skončí v **Žádostech**.
- Dokud žádost nikdo nepřijal, odesílatel může poslat **jen jednu zprávu**. Další pokus server odmítne se srozumitelnou hláškou „Počkej, až hráč žádost přijme.“ Tím se brání spamu.
- Příjemce v Žádostech vidí jméno, fotku a celou první zprávu. Pisatel **nevidí, jestli si ji příjemce přečetl**, dokud žádost nepřijme (moje rozhodnutí, stejně jako na Instagramu).
- Akce příjemce:
  - **Přijmout** – konverzace se přesune do konverzací a oba si můžou psát.
  - **Smazat** – žádost zmizí. Pisatel nedostane žádné upozornění (moje rozhodnutí):
    - Pisatel vidí konverzaci ve svém seznamu normálně, svou zprávu jako „odesláno“ (nikdy „přečteno“). Další zpráva dostane stejnou hlášku „Počkej, až hráč žádost přijme.“, takže se nedozví, jestli příjemce žádost smazal, nebo ji jen neotevřel.
    - Po 30 dnech od smazání smí pisatel poslat jednu novou zprávu. Ta vytvoří čerstvou žádost. Starou zprávu příjemce už neuvidí (`cleared_at` = čas smazání).
  - **Zablokovat** – použije existující `BlockService::block` a žádost smaže.
- Když příjemce na žádost **odpoví**, znamená to totéž co přijetí.
- Když si dva hráči začnou psát a mezitím se z nich stanou přátelé nebo příjemce začne pisatele sledovat, otevřená žádost se při dalším načtení automaticky přesune do konverzací (moje rozhodnutí).

### 3. Psaní konkrétnímu hráči
- Na **cizím profilu** (`SocialHomeView` s `profileID`) je vedle tlačítka Sledovat tlačítko **„Zpráva“**. Otevře chat s tímto hráčem, existující nebo prázdný nový. Konverzace na serveru vznikne až s první zprávou.
- V záložce **Zprávy** je vpravo nahoře tlačítko pro **novou zprávu**. Otevře vyhledávání hráčů přes stávající `searchUsers` a nahoře ukáže přátele, které hráč sleduje.
- Zablokovanému hráči nejde napsat, a to oběma směry (`blockedEitherWay`). Tlačítko „Zpráva“ se u něj neukáže.
- **Soukromý profil** (`users.visibility = 'private'`) smí dostávat zprávy **jen od přátel** (rozhodnutí uživatele). Cizí lidé mu nemůžou poslat ani žádost: `can_message = false`, `reason = 'private'`. Obecně platí, že kdo hráče nesmí vidět (`SocialPeople::canSee`, tedy neaktivní účet, soukromý profil, blokace), ten mu nesmí ani psát. Pokud se z přátel stanou zase cizí lidé a profil je soukromý, existující konverzace zůstane vidět, ale nová zpráva nejde poslat (moje rozhodnutí).

### 4. Záložka Zprávy
- Nahoře přepínač **Konverzace / Žádosti**. U Žádostí je číslo, když nějaké čekají.
- Řádek konverzace ukazuje fotku, jméno, poslední zprávu (u mé s „Ty: “) a čas („před 5 min“, „včera“). Nepřečtené jsou tučně s tečkou `Theme.brand`.
- Řazení podle poslední zprávy, novější nahoře. Stránkování po 30.
- Tah dolů obnoví seznam stejně jako feed. Seznam se na obrazovce sám obnovuje každých 5 s (`liveInterval`, jako feed).
- Prázdný stav vysvětlí, k čemu Zprávy jsou („Domluv si zápas…“), a nabídne tlačítko Nová zpráva.

### 5. Chat
- Bubliny: moje vpravo v `Theme.brand`, cizí vlevo tmavě. Časové oddělovače mezi dny a po pauze delší než 1 h (moje rozhodnutí).
- Hlavička s fotkou a jménem. Klepnutí otevře profil. Menu ⋯ nabízí Nahlásit, Zablokovat a Smazat konverzaci.
- Dlouhé podržení zprávy: Kopírovat, u mé Smazat, u cizí Nahlásit.
- Otevřený chat se ptá na nové zprávy **každé 2 s** (`after=<poslední id>`). V pozadí se dotazování zastaví (`scenePhase`).
- Starší zprávy se načtou při scrollu nahoru, po 50.
- Otevřením chatu se zprávy označí jako přečtené.
- Pole pro text roste do 5 řádků. Odeslat jde jen neprázdnou zprávu. Neodeslaná zpráva zůstane v chatu s „Nepodařilo se odeslat – zkusit znovu“.

### 6. Bezpečnost (Safety Shield)
- **Lexikon inline:** text se před uložením prožene `ProfanityFilter` (stejný lexikon jako komentáře). Zakázané výrazy server odmítne s chybou, kterou aplikace ukáže pod polem (moje rozhodnutí: zpráva se nedoručí, místo aby se skryla dodatečně).
- **Žádný automatický AI sken soukromých zpráv** (moje rozhodnutí). Celý sken poskytovatelem moderace proběhne až po nahlášení. Nový `MessageAdapter` (typ `message`) se zaregistruje do `SafetyShield`, takže nahlášení, rozhodnutí admina a strike jdou stejnou cestou jako u komentářů. Admin v Trust & Safety Center uvidí nahlášenou zprávu a 5 zpráv před ní jako kontext.
- **Omezení:** `assertCanPublish(userId, 'message')`, takže publish_ban a suspendace blokují i zprávy. `RateLimiter` pustí nejvýš 30 zpráv za minutu a nejvýš 20 nových žádostí za den na hráče (moje rozhodnutí).
- **Blokování:** po zablokování nejde psát ani jedním směrem. Existující konverzace zmizí ze seznamu obou, data zůstanou kvůli případnému nahlášení. Po odblokování se zase ukáže.

### 7. Upozornění
- **Push** o nové zprávě: titulek se jménem pisatele, tělo s prvními ~100 znaky. U žádosti „chce ti poslat zprávu“ bez textu (moje rozhodnutí: text cizího člověka se neukáže na zamčené obrazovce). Nová metoda `SocialPush::message`. Globální přepínače pushů dnes neexistují (0018 je jen `social_push_log`), takže první verze žádný systém nastavení nestaví. Místo toho jde **ztlumit konkrétní konverzaci** (`muted` u účastníka, položka v menu ⋯ chatu). Ztlumená konverzace push nepošle, ale nepřečtené se dál počítají (moje rozhodnutí).
- Pushe se seskupují: každý má `thread-id` podle konverzace, takže je iOS složí pod sebe. Přes `social_push_log` server pošle nejvýš jeden push na konverzaci za 10 s (moje rozhodnutí).
- Push nepřijde, když má příjemce stejný chat právě otevřený. Řeší to aplikace: push na popředí potlačí, pokud je otevřený chat s tímto hráčem.
- Klepnutí na push otevře Social → Zprávy → daný chat (rozšíření stávající cesty přes `SocialNotificationsModel.openRequest` / `PushRegistrar.pendingRoute`).
- **Odznak** na záložce Zprávy ukazuje počet konverzací s nepřečtenými zprávami. **Žádosti se do odznaku ani do ikony aplikace nepočítají**: mají jen číslo u přepínače Žádosti, takže cizí člověk nemůže nikomu zvednout odznak (moje rozhodnutí). Push o žádosti nese stejnou hodnotu `badge` jako bez ní. Do ikony aplikace se přičte k nepřečteným upozorněním, protože `setBadgeCount` už teď nastavuje `SocialNotificationsModel`.
- Zprávy **nejdou** do seznamu upozornění (zvoneček). Mají vlastní záložku.

## Mimo rozsah (teď)

- Fotky, hlasové zprávy, GIFy a nálepky ve zprávách.
- Pozvánka na zápas jako zvláštní typ zprávy a sdílení příspěvku nebo zápasu do zprávy.
- Reakce na zprávy, odpovědi na konkrétní zprávu, úprava zpráv.
- Skupinové konverzace.
- Indikátor „píše…“ a online stav.
- Odpověď na Story zprávou.
- Šifrování end-to-end. Zprávy čte server a admin po nahlášení.
- Web verze zpráv.

## Anti-cíle (selhání, i kdyby to technicky fungovalo)

- Cizí člověk dokáže druhého zaplavit zprávami nebo obejít blokování.
- Text od cizího člověka se objeví na zamčené obrazovce dřív, než příjemce žádost přijme.
- Zprávy se zdvojí nebo ztratí při špatném signálu (proto `client_id`).
- Chat se trhá nebo skáče při každém pollingu (aktualizace musí jen přidávat na konec a nesmí přerenderovat celý seznam).

## Přístupy

| Přístup | Co dává | Co stojí | Volba |
|---|---|---|---|
| **A: vlastní backend + polling + push** | Data na jednom místě, Safety Shield a blokování fungují rovnou, testy v `tests/social` | Zpoždění 2 s v otevřeném chatu, víc požadavků na server | **Vybráno uživatelem** |
| B: Firebase Firestore | Okamžité doručení | Data mimo vlastní DB, moderaci a blokování by bylo potřeba synchronizovat | Zamítnuto |
| C: WebSockety | Okamžité doručení | Další trvalý server vedle PHP/XAMPP | Zamítnuto |

## Datový model (moje rozhodnutí, builder může upravit detaily)

`0019_messages.sql` v `dartiqo_social`:

- `social_conversations`: `id`, `uuid`, `user_low`, `user_high` (unikátní dvojice), `state ENUM('request','active')`, `requested_by`, `requested_at`, `accepted_at`, `last_message_id`, `last_message_at`, `created_at`.
- `social_conversation_members`: `(conversation_id, user_id)` PK, `last_read_message_id`, `cleared_at`, `hidden` (smazáno u sebe), `declined_at` (smazaná žádost, kvůli 30 dnům), `muted`.
- `social_messages`: `id`, `uuid`, `conversation_id`, `author_id`, `client_id` (unikátní s `author_id`), `body`, `deleted_at`, `moderation_state` (pro výsledek po nahlášení), `created_at`. Index `(conversation_id, id)`.
- Push používá existující `social_push_log` (klíč podle konverzace kvůli 10 s oknu).

## API (moje rozhodnutí)

- `GET  /api/v1/social/messages/conversations?box=inbox|requests&cursor=` – seznam a `unread`, `requests` počty.
- `GET  /api/v1/social/messages/unread` – jen počty pro odznak, volá se levně s feedem nebo s `live`.
- `GET  /api/v1/social/messages/with/{publicId}` – konverzace s hráčem (nebo `null`) a jestli mu smím psát (`can_message`, `reason`).
- `GET  /api/v1/social/messages/{uuid}?after=&before=` – zprávy, `other_last_read_id`.
- `POST /api/v1/social/messages/to/{publicId}` – odeslání (`body`, `client_id`). Konverzaci podle potřeby založí.
- `POST /api/v1/social/messages/{uuid}/read`, `/accept`, `/decline`, `/hide`.
- `POST /api/v1/social/messages/item/{uuid}/delete`.
- Nahlášení jde přes existující report endpoint Safety s `content_type=message`.

## Co nechávám builderovi

- Přesné rozdělení tříd v `app/Social/Messages/` a v appce `Features/Social/Messages/`.
- Vzhled bublin a řádků v rámci stávajícího `Theme`.
- Jak přesně napojit routu pushe na otevření chatu.
- Testy: backendové testy pro pravidla žádostí, blokování, idempotenci `client_id` a rate limit. V appce decode testy modelů jako `SocialPostDecodeTests`.
