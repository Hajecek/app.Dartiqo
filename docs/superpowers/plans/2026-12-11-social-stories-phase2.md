# Social Stories, fáze 2 (řada a přehrávač): implementační plán

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Cíl:** Řada Stories nahoře ve feedu a celoobrazovkový přehrávač (zobrazení, emoji reakce, diváci, smazání) nad hotovým backendem z fáze 1.

**Architektura:**
- **API:** modely a volání v novém `Dartiqo/Data/Online/SocialStoriesAPI.swift` (rozšíření `SocialAPI`).
- **Stav řady:** `SocialStoriesModel` (@Observable) drží autory z `GET /stories` a lokálně je upravuje (viděno, reakce, smazání). Pořadí a skrytí prošlých Stories počítá čistá funkce, aby šla testovat.
- **Vykreslení:** sdílený pohled `StoryCanvas` se vzorcem `k = šířka plátna / 1080`. Ten samý pohled použije builder ve fázi 3.
- **Přehrávač:** čistý stavový automat `StoryPlayback` (kde jsem, co je další, kolik trvá) a nad ním pohled `SocialStoryPlayerView`.
- **Navigace z přehrávače** (profil, #tag) jde přes existující `SocialLink` URL a `openURL`, který už obsluhuje `.socialLinkRouting()` nad feedem.

**Technologie:** SwiftUI (iOS 27), AVFoundation, Swift Testing (`DartiqoTests`).

**Spec:** `docs/superpowers/specs/2026-12-11-social-stories-design.md` (Cíle 1 a 2, „Model dat“, Fáze 2). Fáze 1 (backend) je hotová na větvi `claude/dartiqo-social` (commity `16cfb10..1d16305`).

## Globální pravidla

**Repozitáře a příkazy:**
- **App:** worktree `/Users/hajecek/Desktop/Apps/Dartiqo/.claude/worktrees/stories-builder-24h-9e30ce`, větev `claude/stories-builder-24h-9e30ce`. Projekt používá synchronizované složky Xcode: nový soubor ve `Dartiqo/…` nebo `DartiqoTests/` se do targetu přidá sám.
- **Build:** `xcodebuild -project Dartiqo.xcodeproj -scheme Dartiqo -destination 'id=DB053693-2CCD-4278-B004-672790F8E07F' -derivedDataPath /private/tmp/claude-501/s/131297037343/scratchpad/dd build -quiet`
- **Testy:** totéž s `test -only-testing:DartiqoTests/<Suite>` místo `build`.
- **Backend pro ruční ověření:** worktree `/Applications/XAMPP/xamppfiles/htdocs/dartiqo/.claude/worktrees/dartiqo-social`, PHP `/Applications/XAMPP/xamppfiles/bin/php`. Do backendu se v této fázi nic nepíše.

**Kód:**
- Před čtením kódu se ptej grafu (`graphify query "…"`). Po změnách spusť `graphify update .`. `graphify-out/` se necommituje.
- Nové soubory jdou do `Dartiqo/Features/Social/Stories/`, kromě API (`Dartiqo/Data/Online/SocialStoriesAPI.swift`).
- Texty v UI jsou česky. Barvy jen z `Theme`; nová barva se přidá jako pojmenovaná do `Theme`. Výjimka: barva textové vrstvy přichází v datech jako hex (`#RRGGBB`) a převádí se za běhu.
- Animace respektují `accessibilityReduceMotion`.
- Žádná mock data, všechno přes API.

**Data ze serveru (fáze 1, neměnit):**
- Řada: `GET api/v1/social/stories` → `{ok, authors:[{author, stories:[Story], allSeen, latestAt}]}`.
- Story: `{id, author, mine, createdAt, expiresAt, audience, background{kind: photo|video|gradient, gradient?, width?, height?, durationMs?, hasPoster, mediaUrl?, posterUrl?}, layers:[Layer], seen, myReaction?, viewCount?}`. `viewCount` posílá server jen u vlastní Story.
- Vrstva: `{id, type, v, x, y, scale, rotation, z, style:{}, data:{}}`. `x`, `y` jsou 0–1 (střed vrstvy). `scale` je 0.3–4, `rotation` v radiánech.
- Typy a jejich obsah:

  | Typ | `data` | `style` |
  |---|---|---|
  | `text` | `{text}` | `{font: classic\|bold\|mono\|serif\|rounded, color: "#RRGGBB", background: none\|solid\|translucent, align: left\|center\|right, size: 16–200, width: 200–1000}` |
  | `mention` | `{username, publicId}` | `{variant}` |
  | `hashtag` | `{tag}` | `{variant}` |
  | `location` | `{name, lat?, lng?}` | `{variant}` |
  | `time` | `{at}` (ISO) | `{variant}` |
  | `emoji` | `{emoji}` | `{}` |
  | `playWithMe` | `{}` | `{variant}` |
  | `match`, `achievement`, `record` | | Vykreslí až fáze 4. Teď se přeskočí jako neznámý typ. |

  `variant` je `light|dark|translucent`.
- Přechody: `dusk, ember, ocean, forest, violet, steel, sunrise, night`.
- Ostatní volání (vše POST s JSON tělem, odpověď `{ok:true}`):
  - `stories/{id}/view`.
  - `stories/{id}/react` s tělem `{emoji}`.
  - `stories/{id}/delete`.
  - `GET stories/{id}/viewers` → `{viewers:[{author, viewedAt, reaction?}]}`.
- Média: `mediaUrl`/`posterUrl` jsou relativní cesty a stahují se přes `SocialAPI.media(path:)`. Video se přehrává přes `AVURLAsset` s `SocialAPI.mediaHeaders`.
- Emoji reakcí jsou stejná sada jako u příspěvků: `SocialAPI.emojis`.

**Chování (ze specu):**
- Plátno 1080 × 1920 se do obrazovky vejde celé (letterbox), nikdy se neořízne.
- `k = zobrazená šířka plátna / 1080` násobí velikost písma, šířku zalomení, odsazení i základní velikost nálepek. `scale` a `rotation` se aplikují až potom.
- Délka Story: fotka a přechod 5 s. Video `durationMs`, nejvýš 15 000 ms; bez `durationMs` 5 s.
- Pořadí řady: já první, pak autoři s neviděnými Stories, pak viděné. Uvnitř skupiny nejnovější `latestAt` první.
- Chyba načtení řady nesmí ovlivnit feed. Řada se pak skryje, nebo zůstane naposledy úspěšně načtený stav.

## Rozhodnutí v plánu (moje)

1. **Kroužek „Tvoje Story +“ bez aktivní Story** potřebuje builder (fáze 3). Řada má proto parametr `onCreate: (() -> Void)?`. Dokud je `nil`, kroužek „+“ se neukazuje. Fáze 3 ho jen zapojí.
2. **Pořadí řady se přepočítá jen při načtení.** Lokální „viděno“ změní prstenec hned, ale autor se v řadě nepřesune, dokud se řada znovu nenačte. Kroužky tak neskáčou, zatímco je přehrávač otevřený.
3. **Prošlá Story se schová i bez sítě.** Řada i přehrávač při otevření vynechají Stories s `expiresAt <= now`. Story, která právě hraje, se dohraje.
4. **Profil a #tag z přehrávače:** přehrávač se zavře a odkaz se otevře přes `openURL(SocialLink…url)` v navigaci feedu.
5. **Vzhled nálepek a základní velikosti** jsou v bodech plátna jako konstanty v `StoryCanvas`, aby je builder ve fázi 3 sdílel:
   - Písmo nálepky: 52.
   - Emoji: 170.
   - Výška nálepky: 96.

## Hlavní rizika pro uživatele (Review Focus)

1. **Na jiném displeji vypadá Story jinak.** Na iPhonu SE i na Pro Max musí text zalomit stejně. Geometrii hlídá test `StoryCanvasGeometryTests` (Task 3).
2. **Story prošla během prohlížení feedu.** Po návratu do feedu nebo při otevření přehrávače se už neukáže. Hlídá test `arrangeDropsExpired` (Task 2).
3. **Smazání poslední vlastní Story** zavře přehrávač, nebo přejde na dalšího autora. Vlastní kroužek zmizí bez nového načtení. Hlídá test `removeLastStoryDropsAuthor` (Task 2) a `StoryPlayback` testy (Task 4).
4. **Server vrátí neznámý typ vrstvy nebo `[]` místo `{}`** u starší Story. Dekódování nespadne a vrstvu přeskočí. Hlídá test `unknownLayerIsSkipped` (Task 1).
5. **Pomalé video nebo chyba média.** Ukazatel průběhu stojí, dokud se pozadí nenačte. Po chybě se Story po 5 s přeskočí a přehrávač se nezasekne. Hlídá test `waitsForMedia` (Task 4).

---

### Task 1: Modely a API klient

**Soubory:**
- Vytvořit: `Dartiqo/Data/Online/SocialStoriesAPI.swift`
- Upravit: `Dartiqo/Data/Online/SocialAPI.swift`. `request(...)` a `OK` z `private` na internal, aby je rozšíření v jiném souboru mohlo volat. Nic jiného se nemění.
- Test: `DartiqoTests/SocialStoryDecodeTests.swift`

**Rozhraní, které úkol vytvoří:**
```swift
struct SocialStory: Decodable, Identifiable, Equatable {
    var id: String; var author: SocialAuthor; var mine: Bool
    var createdAt: String; var expiresAt: String; var audience: SocialAudience
    var background: SocialStoryBackground; var layers: [SocialStoryLayer]
    var seen: Bool; var myReaction: String?; var viewCount: Int?
    var created: Date { get }; var expires: Date { get }
    func isExpired(_ now: Date = .now) -> Bool    // expires <= now
    var durationSeconds: Double { get }           // 5; video: min(durationMs, 15000)/1000, bez durationMs 5
}
struct SocialStoryBackground: Decodable, Equatable {
    enum Kind: String, Decodable { case photo, video, gradient }
    var kind: Kind; var gradient: String?; var width: Int?; var height: Int?
    var durationMs: Int?; var hasPoster: Bool; var mediaUrl: String?; var posterUrl: String?
}
struct SocialStoryLayer: Decodable, Identifiable, Equatable {
    enum Variant: String { case light, dark, translucent }   // neznámá → .light
    enum Content: Equatable {
        case text(SocialStoryText)
        case mention(username: String, publicId: String)
        case hashtag(String)
        case location(SocialLocation)
        case time(Date)
        case emoji(String)
        case playWithMe
        case unsupported(String)   // neznámý typ, poškozená data, match/achievement/record do fáze 4
    }
    var id: String; var x: Double; var y: Double; var scale: Double; var rotation: Double; var z: Int
    var variant: Variant; var content: Content
}
struct SocialStoryText: Equatable {
    enum Font: String { case classic, bold, mono, serif, rounded }      // neznámý → .classic
    enum Background: String { case none, solid, translucent }           // neznámé → .none
    enum Align: String { case left, center, right }                     // neznámé → .center
    var text: String; var font: Font; var color: String; var background: Background
    var align: Align; var size: Double; var width: Double
}
struct SocialStoryTrayAuthor: Decodable, Identifiable, Equatable {
    var author: SocialAuthor; var stories: [SocialStory]; var allSeen: Bool; var latestAt: String
    var id: String { author.publicId }
}
struct SocialStoryViewer: Decodable, Identifiable, Equatable {
    var author: SocialAuthor; var viewedAt: String; var reaction: String?
    var id: String { author.publicId }
}
extension SocialAPI {
    func stories() async throws -> [SocialStoryTrayAuthor]
    func viewStory(_ id: String) async throws
    func reactStory(_ id: String, emoji: String) async throws
    func storyViewers(_ id: String) async throws -> [SocialStoryViewer]
    func deleteStory(_ id: String) async throws
}
```

Pravidla dekódování:
- `SocialStoryLayer` dekóduje `style` a `data` tolerantně. `{}`, `[]` i chybějící klíč znamenají prázdný objekt.
- Chybějící nebo špatná data u známého typu dají `.unsupported(type)`, ne chybu.
- Pole `layers` se dekóduje po jedné vrstvě, takže jedna špatná vrstva nezahodí Story.
- `scale` se omezí na 0.3–4.

- [ ] **Krok 1: Napiš padající testy** `SocialStoryDecodeTests` (`@MainActor struct`, Swift Testing, JSON jako řetězce ve stylu `SocialPostDecodeTests`):
  - `trayDecodes`:
    - Vstup: řada se dvěma autory. První má jednu Story s pozadím `gradient` (`"gradient":"dusk"`, `mediaUrl:null`), vrstvou `text` (všechny styly) a vrstvou `mention`.
    - `authors.count == 2`.
    - `layers[0].content == .text(SocialStoryText(text: "Ahoj", font: .bold, color: "#FFCC00", background: .translucent, align: .left, size: 64, width: 800))`.
    - `layers[1].content == .mention(username: "pepa", publicId: "p2")`.
    - `background.kind == .gradient`.
  - `unknownLayerIsSkipped`:
    - Vstup: vrstvy typu `bingo`, `match` a `emoji` s `"style":[]`.
    - První dvě mají content `.unsupported("bingo")` a `.unsupported("match")`.
    - Třetí je `.emoji("🎯")`.
    - Story se dekóduje.
  - `brokenLayerKeepsStory`:
    - Vstup: vrstva `text` bez `data.text` a vrstva `hashtag` `{tag:"darts"}`.
    - Výsledek je `[.unsupported("text"), .hashtag("darts")]`.
  - `durationAndExpiry`:
    - Video s `durationMs: 9000` má `durationSeconds == 9`.
    - Video s `durationMs: 40000` má `durationSeconds == 15`.
    - Fotka má `durationSeconds == 5`.
    - `isExpired(SocialDate.parse(expiresAt))` je `true`.
    - Čas o sekundu dřív dá `false`.
  - `mineHasViewCount`:
    - Vlastní Story má `viewCount == 3` a `audience == .friends`.
    - Cizí Story má `viewCount == nil`.
- [ ] **Krok 2:** Spusť `-only-testing:DartiqoTests/SocialStoryDecodeTests`. Očekávání: build selže, protože `SocialStory` neexistuje.
- [ ] **Krok 3:** Implementuj modely a čtyři volání API:
  - Cesty jsou `api/v1/social/stories…`.
  - `stories()` je GET a rozbalí `authors`.
  - `storyViewers` rozbalí `viewers`.
  - `view`, `react` a `delete` jsou POST s tělem `[:]` nebo `["emoji": emoji]` a dekódují `OK`.
- [ ] **Krok 4:** Spusť testy. Očekávání: PASS. Pak spusť celý build.
- [ ] **Krok 5:** Commit `Stories: models and API client`.

### Task 2: Stav řady (`SocialStoriesModel`)

**Soubory:**
- Vytvořit: `Dartiqo/Features/Social/Stories/SocialStoriesModel.swift`
- Test: `DartiqoTests/SocialStoriesModelTests.swift`

**Rozhraní:**
- Používá z Tasku 1: `SocialStoryTrayAuthor`, `SocialStory`, `SocialAPI.stories/viewStory/reactStory/deleteStory`.
- Vytvoří:
```swift
enum SocialStoryTray {
    /// Vyhodí prošlé Stories, autory bez Stories, seřadí: já (myPublicId), neviděné, viděné; uvnitř latestAt sestupně.
    /// allSeen se přepočítá z `seen` zbylých Stories.
    static func arrange(_ authors: [SocialStoryTrayAuthor], me: String?, now: Date) -> [SocialStoryTrayAuthor]
}
@MainActor @Observable final class SocialStoriesModel {
    private(set) var authors: [SocialStoryTrayAuthor]
    private(set) var loaded: Bool
    func reload() async                       // chyba: autoři zůstanou jak byli, nic se nehází
    func markSeen(_ storyID: String)          // lokálně seen=true, allSeen přepočítá; POŘADÍ NEMĚNÍ; jednou za Story pošle viewStory (chyba se ignoruje)
    func react(_ storyID: String, emoji: String) async -> Bool   // lokálně myReaction, při chybě vrátí původní a false
    func delete(_ storyID: String) async -> Bool                 // po úspěchu remove
    func remove(_ storyID: String)            // vyndá Story; autor bez Stories zmizí
    var myAuthor: SocialStoryTrayAuthor? { get }                 // autor s mine Stories
    func authors(now: Date) -> [SocialStoryTrayAuthor]           // authors bez prošlých Stories, stejné pořadí
}
```
- `reload()` uloží výsledek `arrange(…, me: DartiqoAccount.shared.user?.publicId, now: .now)`.
- Odeslání `viewStory` hlídá množina už odeslaných id.
- Bez `SocialAPI()` (nepřihlášen) je `authors = []` a `loaded = true`.

- [ ] **Krok 1: Napiš padající testy.** Data stav pomocnou funkcí `story(id:, seen:, expires:)`:
  - `arrangeOrdersMeUnseenSeen`:
    - Vstup: viděný autor B (latest 10:00), neviděný C (9:00), neviděný D (11:00), já A (viděno, 8:00).
    - Pořadí je `[A, D, C, B]`.
  - `arrangeDropsExpired`:
    - Vstup: autor se dvěma Stories, jedna prošlá. Druhý autor má jen prošlou Story.
    - První autor má jednu Story. Druhý autor zmizí.
    - `allSeen` se přepočítá ze zbylé Story.
  - `markSeenKeepsOrder`:
    - Model naplněný přes testovací init `SocialStoriesModel(authors:)`.
    - `markSeen` neviděné Story prvního cizího autora nastaví `seen` i `allSeen`.
    - Pořadí id autorů se nezmění.
  - `removeLastStoryDropsAuthor`:
    - `remove` jediné Story autora vyřadí autora z `authors`.
    - `remove` jedné ze dvou Stories autora nechá.
- [ ] **Krok 2:** Spusť `-only-testing:DartiqoTests/SocialStoriesModelTests`. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj. Testovací `init(authors:)` je internal a nastaví `loaded = true`.
- [ ] **Krok 4:** Spusť testy. Očekávání: PASS.
- [ ] **Krok 5:** Commit `Stories: tray model`.

### Task 3: `StoryCanvas`, sdílené vykreslení

**Soubory:**
- Vytvořit: `Dartiqo/Features/Social/Stories/StoryCanvas.swift` (geometrie, plátno, pozadí).
- Vytvořit: `Dartiqo/Features/Social/Stories/StoryLayerViews.swift` (text a nálepky).
- Upravit: `Dartiqo/Design/Theme.swift`. Přidat `static let storyGradients: [String: [Color]]` s osmi klíči z Globálních pravidel. Barvy volí implementer; dva až tři odstíny na přechod, tmavé a čitelné pod bílým textem. Fallback pro neznámý klíč je `night`.
- Test: `DartiqoTests/StoryCanvasGeometryTests.swift`

**Rozhraní:**
```swift
struct StoryCanvasGeometry: Equatable {
    static let size = CGSize(width: 1080, height: 1920)
    /// Největší 9:16 obdélník, který se vejde do `container` (letterbox), vystředěný.
    init(container: CGSize)
    var frame: CGRect          // v souřadnicích containeru
    var k: CGFloat             // frame.width / 1080
    func point(x: Double, y: Double) -> CGPoint   // střed vrstvy v lokálních souřadnicích plátna
}
enum StoryCanvasMetrics {      // body plátna, sdílí builder
    static let stickerFont: CGFloat = 52
    static let stickerHeight: CGFloat = 96
    static let emojiSize: CGFloat = 170
    static let textPadding: CGFloat = 24   // vodorovné i svislé odsazení podkladu textu
}
struct StoryCanvas: View {
    var background: StoryBackgroundSource  // .remote(SocialStoryBackground) teď; builder přidá lokální
    var layers: [SocialStoryLayer]
    var playing: Bool = true                // video hraje/stojí
    var onMediaReady: (Bool) -> Void = { _ in }    // true = pozadí načteno, false = chyba
    var onTapLayer: ((SocialStoryLayer) -> Void)? = nil
}
enum StoryBackgroundSource: Equatable { case remote(SocialStoryBackground) }
extension Color { init?(storyHex: String) }   // "#RRGGBB" → Color, jinak nil
```

Vykreslení:
- Plátno má `frame` z geometrie a kolem černý letterbox.
- Pozadí:
  - Přechod je `LinearGradient` shora dolů z `Theme.storyGradients` a hned volá `onMediaReady(true)`.
  - Fotka se načte přes `SocialMediaCache.shared.image(path:)`, vyplní plátno (`scaledToFill`) a ořízne se na plátno.
  - Video ukáže nejdřív poster (`posterUrl`) a hraje přes `AVPlayer`/`AVURLAsset` s `mediaHeaders`. Video hraje se zvukem (`SocialVideoAudio.prepare(withSound: true)`). Pauza a přehrávání se řídí `playing`.
  - Připravenost videa hlásí status položky `.readyToPlay`, chybu `.failed`.
- Vrstvy se řadí podle `z`. `.unsupported` se přeskočí.
- Každá vrstva se umístí na `point(x:y:)`, dostane `scaleEffect(scale)` a `rotationEffect(.radians(rotation))`.
- Klepnutí volá `onTapLayer`, jen když není `nil`, a jen u nálepek mention, hashtag, playWithMe.
- **Text:**
  - Font podle stylu:

    | Styl | Font |
    |---|---|
    | `classic` | `.system(size:, weight: .semibold)` |
    | `bold` | `.system(size:, weight: .black)` |
    | `mono` | `.system(size:, weight: .bold, design: .monospaced)` |
    | `serif` | `.system(size:, weight: .semibold, design: .serif)` |
    | `rounded` | `.system(size:, weight: .bold, design: .rounded)` |

  - Velikost písma je `size*k`. Text má `frame(width: width*k)` a zarovnává se podle `align` (`multilineTextAlignment` i rámeček).
  - Barva je `Color(storyHex:) ?? .white`.
  - Podklad:
    - `solid` = plná barva podle kontrastu (bílý text na černé, jinak text na bílé).
    - `translucent` = `black.opacity(0.45)`.
  - Odsazení je `textPadding*k` a rohy mají poloměr `20*k`.
- **Nálepky** (výška `stickerHeight*k`, písmo `stickerFont*k`, kapsle):
  - Obsah:
    - `mention`: „@username“.
    - `hashtag`: „#tag“.
    - `location`: ikona `mappin.circle.fill` a název.
    - `time`: čas `HH:mm` v místní zóně.
    - `playWithMe`: ikona terče a „Zahraj si se mnou“.
  - Varianta:
    - `light` = bílé pozadí, `Theme.cardInk` text.
    - `dark` = `Theme.cardInk` pozadí, bílý text.
    - `translucent` = `.ultraThinMaterial`, bílý text.
  - `emoji`: samotné emoji velikosti `emojiSize*k`.

- [ ] **Krok 1: Napiš padající testy** `StoryCanvasGeometryTests`:
  - `fitsTallContainer`: container 390×844 → `frame.width == 390`, `frame.height ≈ 693.33`, `frame.minY ≈ 75.33`, `k ≈ 0.3611`.
  - `fitsWideContainer`: container 1000×1000 → `frame.height == 1000`, `frame.width == 562.5`, `frame.minX == 218.75`.
  - `pointScales`: v containeru 540×960 dá `point(x: 0.5, y: 0.25)` hodnotu `(270, 240)` a `k == 0.5`.
  - `hexColor`:
    - `Color(storyHex: "#FFCC00") != nil`.
    - `Color(storyHex: "FFCC00") == nil`.
    - `Color(storyHex: "#GGGGGG") == nil`.
- [ ] **Krok 2:** Spusť `-only-testing:DartiqoTests/StoryCanvasGeometryTests`. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj geometrii, `Color(storyHex:)`, plátno, pozadí a vrstvy. Přidej `#Preview` s přechodem `ember` a jednou vrstvou každého podporovaného typu.
- [ ] **Krok 4:** Spusť testy (PASS) a celý build.
- [ ] **Krok 5:** Commit `Stories: shared canvas renderer`.

### Task 4: Přehrávač, navigace a čas

**Soubory:**
- Vytvořit: `Dartiqo/Features/Social/Stories/StoryPlayback.swift` (čistý stav).
- Vytvořit: `Dartiqo/Features/Social/Stories/SocialStoryPlayerView.swift`.
- Test: `DartiqoTests/StoryPlaybackTests.swift`

**Rozhraní:**
- Používá z Tasků 1–3: `SocialStoriesModel`, `StoryCanvas`, `SocialStory.durationSeconds`, `SocialAvatar`, `SocialDate.relative`.
- Vytvoří:
```swift
struct StoryPlayback: Equatable {
    enum Step: Equatable { case story, close }
    var authorIDs: [String]            // pořadí autorů při otevření
    var authorIndex: Int
    var storyIndex: Int
    var elapsed: Double                // sekundy aktuální Story
    var mediaReady: Bool               // dokud false, čas neběží
    var mediaFailedAt: Date?           // chyba média: Story se přeskočí po 5 s od chyby
    /// Start u autora; u autora začne první neviděnou Story (všechny viděné → první).
    init(authors: [SocialStoryTrayAuthor], start authorID: String)
    mutating func next(storyCounts: [Int]) -> Step       // další Story, pak další autor, za posledním .close
    mutating func previous(storyCounts: [Int])           // předchozí Story / poslední Story předchozího autora / u první Story začne znovu
    mutating func advance(by dt: Double, duration: Double, storyCounts: [Int]) -> Step  // když neběží (paused/!mediaReady), nic; po dosažení duration volá next
    mutating func storyRemoved(storyCounts: [Int]) -> Step   // po smazání: index platí dál pro další Story; nic nezbylo → next autor / .close
}
struct SocialStoryPlayerView: View {
    init(model: SocialStoriesModel, startAuthor: String, onOpen: @escaping (SocialLink) -> Void)
}
```
- `storyCounts[i]` je počet Stories autora `authorIDs[i]` v `model.authors(now:)`. Autor, který mezitím zmizel, má 0 a přeskočí se.
- `advance` se pozastaví, když `mediaReady == false`. Výjimka: od `mediaFailedAt` uběhlo 5 s, pak se zavolá `next`.

**Pohled:**
- Celoobrazovkový černý.
- Nahoře proužky průběhu, jeden na Story autora:
  - Hotové Stories jsou plné, budoucí prázdné, aktuální podle `elapsed/duration`.
  - Barva bílá, pozadí proužku `white.opacity(0.3)`.
- Pod proužky hlavička: `SocialAvatar` 32, jméno, `SocialDate.relative(created)` a vpravo křížek. Klepnutí na avatar nebo jméno zavře přehrávač a zavolá `onOpen(.user(publicId))`.
- Uprostřed `StoryCanvas` aktuální Story:
  - `playing = !paused`.
  - `onMediaReady` nastaví `mediaReady`, nebo při chybě `mediaFailedAt`.
  - `onTapLayer`:
    - mention → `.user(publicId)`.
    - hashtag → `.tag(tag)`.
    - playWithMe → `.user(autor)`.
    - Vždy zavřít a pak `onOpen`.
- Čas běží přes `TimelineView(.animation)` nebo smyčku `Task` po 1/30 s a volá `advance`. Při `scenePhase != .active` se pauzuje.
- **Gesta:**
  - Klepnutí v levé třetině → `previous`, jinde → `next`.
  - Podržení (≥ 0.2 s) → pauza a skrytí hlavičky a proužků, puštění → pokračování.
  - Tah dolů > 120 bodů → zavřít. Během tahu se obsah posouvá a zmenšuje. Při `reduceMotion` jen zavřít bez efektu.
- Při změně Story se zavolá `model.markSeen(story.id)` a `elapsed`, `mediaReady` a `mediaFailedAt` se vynulují.
- **Přednačtení:** po zobrazení Story se spustí `SocialMediaCache.shared.image(path:)` pro fotku nebo poster další Story.
- `.close` zavře přehrávač přes `dismiss()`.
- Story, která během přehrávání vyprší, se dohraje (rozhodnutí 3). `storyCounts` se proto počítá z `model.authors` bez filtru času. Filtr času se použije jen v `init`.

- [ ] **Krok 1: Napiš padající testy** `StoryPlaybackTests` (autoři A s 2, B s 1 a C s 3 Stories):
  - `startsAtFirstUnseen`: start u C, kde je první Story viděná a druhá ne → `authorIndex == 2`, `storyIndex == 1`. Start u B, kde je vše viděné → `storyIndex == 0`.
  - `nextCrossesAuthorsAndCloses`: od A0 dá `next` postupně A1, B0, C0 … C2 a nakonec `.close`.
  - `previousGoesBack`:
    - Z B0 dá `previous` A1.
    - Z A0 zůstane A0 s `elapsed == 0`.
  - `advanceRunsTimer`: `mediaReady = true`, `advance(by: 4.9, duration: 5)` → `.story`, A0. Další `advance(by: 0.2)` → A1, `elapsed == 0`.
  - `waitsForMedia`:
    - S `mediaReady = false` a bez chyby nechá `advance(by: 10)` A0 a `elapsed == 0`.
    - S `mediaFailedAt` před 5 s přejde `advance` na A1.
  - `removedStoryMovesOn`:
    - Na A1 se Story smaže a A má 1 Story. `storyRemoved` přejde na B0.
    - Na C2 se smaže poslední Story posledního autora. Výsledek je `.close`.
  - `skipsVanishedAuthor`: B má mezi tím 0 Stories. `next` z A1 jde na C0.
- [ ] **Krok 2:** Spusť `-only-testing:DartiqoTests/StoryPlaybackTests`. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj `StoryPlayback` a testy pusť do PASS. Pak implementuj `SocialStoryPlayerView` podle popisu výše a přidej `#Preview` bez sítě s modelem z testovacího `init(authors:)` a Stories s přechodem.
- [ ] **Krok 4:** Spusť testy (PASS) a celý build.
- [ ] **Krok 5:** Commit `Stories: player with progress, gestures and preload`.

### Task 5: Akce v přehrávači: reakce, diváci, smazání

**Soubory:**
- Upravit: `Dartiqo/Features/Social/Stories/SocialStoryPlayerView.swift`
- Vytvořit: `Dartiqo/Features/Social/Stories/SocialStoryViewersView.swift`

**Rozhraní:**
- Používá: `SocialStoriesModel.react/delete`, `SocialAPI.storyViewers`, `StoryPlayback.storyRemoved`, `SocialConfirmModal`, `SocialAPI.emojis`.
- Vytvoří: `struct SocialStoryViewersView: View { init(storyID: String) }`.

**Cizí Story:**
- Dole je řada `SocialAPI.emojis`. Moje `myReaction` je zvýrazněná prstencem `Theme.brand`.
- Klepnutí na emoji:
  - Haptika a krátká animace emoji vyletí nahoru (bez animace při `reduceMotion`).
  - Pak `await model.react`.
  - Při `false` se zobrazí krátký text „Reakci se nepodařilo poslat.“ přes Story, na 2 s.
- Během výběru čas neběží. Po klepnutí pokračuje.

**Vlastní Story:**
- Vlevo dole je „Viděno N“ (`viewCount ?? 0`, ikona oka).
  - Otevře `SocialStoryViewersView` jako sheet (`.medium, .large`). Přehrávač je pod ním pozastavený.
  - Sheet ukazuje:
    - Seznam diváků: avatar, jméno, relativní čas a reakce vpravo.
    - Prázdný stav „Zatím to nikdo neviděl.“
    - Chybu s „Zkusit znovu“.
  - Klepnutí na diváka zavře sheet i přehrávač a otevře `onOpen(.user)`.
- Vpravo dole je menu `ellipsis` s položkou „Smazat Story“ (destruktivní).
  - Otevře `SocialConfirmModal(icon: "trash", title: "Smazat Story?", message: "Story zmizí hned i všem, kdo ji ještě neviděli.", confirm: "Smazat")`.
  - Po potvrzení `await model.delete`:
    - Úspěch → `storyRemoved` a pokračování, nebo zavření.
    - Chyba → text „Story se nepodařilo smazat.“
- Během menu, sheetu a modalu je pauza.

- [ ] **Krok 1:** Implementuj akce a pohled diváků. Logika posunu po smazání je už otestovaná v `removedStoryMovesOn` (Task 4).
- [ ] **Krok 2:** Celý build a `-only-testing:DartiqoTests/StoryPlaybackTests -only-testing:DartiqoTests/SocialStoriesModelTests` (PASS).
- [ ] **Krok 3:** Commit `Stories: reactions, viewers and delete in player`.

### Task 6: Řada ve feedu, zapojení a ruční ověření

**Soubory:**
- Vytvořit: `Dartiqo/Features/Social/Stories/SocialStoryRow.swift`
- Upravit: `Dartiqo/Features/Social/SocialHomeView.swift`

**Rozhraní:**
- Používá: `SocialStoriesModel`, `SocialStoryPlayerView(model:startAuthor:onOpen:)`, `SocialLink.url`.
- Vytvoří:
```swift
struct SocialStoryRow: View {
    init(model: SocialStoriesModel, onCreate: (() -> Void)? = nil)
}
```

**Řada:**
- Vodorovný `ScrollView` bez ukazatelů a kroužky 68 bodů se jménem pod nimi (11 bodů, max 1 řádek).
- První je vlastní kroužek „Tvoje Story“:
  - S aktivní Story ji pustí.
  - Bez aktivní Story je to kroužek s „+“, ale jen když `onCreate != nil` (rozhodnutí 1).
- Prstenec:
  - Neviděné: `Theme.brand`, tloušťka 3.
  - Viděné: `white.opacity(0.25)`, tloušťka 2.
- Klepnutí otevře `fullScreenCover` s `SocialStoryPlayerView(startAuthor:)`.
- `onOpen` se provede až po zavření coveru (`onDismiss`) přes `@Environment(\.openURL)` s `link.url`. Odkaz obslouží `.socialLinkRouting()` nad feedem.
- Když `model.authors(now: .now)` je prázdné a `onCreate == nil`, řada se vůbec nevykreslí (žádné prázdné místo).
- Při prvním načtení bez dat se také nic neukazuje (žádný spinner).
- Přístupnost: kroužek je tlačítko s popisem „Story hráče {jméno}, neviděná/viděná“.

**Zapojení v `SocialHomeView`:**
- `@State private var stories = SocialStoriesModel()`.
- Řada je ve `feedContent` nad `feedHeader`, jen když `tab == .feed` a hráč je přihlášený.
- Načtení řady:
  - V `.task` paralelně s `feed.reload()`.
  - V `islandRefresh` přes `async let`, jen pro feed.
  - Při `scenePhase` → `.active` (přes `.onChange`).
  - Při změně `account.user?.publicId`.
- Živý tick feedu (5 s) řadu nenačítá.
- Chyba řady se nikde nehlásí (`feed.error` se nemění).

- [ ] **Krok 1:** Implementuj řadu a zapojení. Celý build a všechny Story suity (`SocialStoryDecodeTests`, `SocialStoriesModelTests`, `StoryCanvasGeometryTests`, `StoryPlaybackTests`) do PASS.
- [ ] **Krok 2: Ruční ověření proti lokálnímu backendu.**
  - Ve worktree backendu spusť na pozadí `php -S 127.0.0.1:8791 index.php` (kořen repa, jako při ověření fáze 1).
  - Appku spusť na simulátoru s proměnnou `DARTIQO_SOCIAL_SERVER=http://127.0.0.1:8791/`.
  - Dvěma účty, které se sledují, vytvoř Stories přes `curl`:
    - Gradient s textovou vrstvou a nálepkami mention, hashtag, time a emoji.
    - Fotka s textem.
    - Tvary těla viz `tests/social/run.php`, blok `// Stories`.
  - Ověř:
    - Řada ukáže kroužky ve správném pořadí.
    - Přehrávač projde obě Stories a přejde na dalšího autora.
    - Po návratu je prstenec šedý.
    - Reakce se objeví v `GET …/viewers` autora.
    - Smazání vlastní Story ji odstraní z řady.
    - Klepnutí na #tag otevře feed tagu.
    - Feed funguje, i když endpoint Stories vrací 500. Ověř dočasně nastavenou špatnou adresou nebo zastaveným serverem po načtení feedu.
  - Udělej screenshoty řady a přehrávače a pošli je uživateli.
  - Testovací účty, Stories a server po ověření odstraň a zastav.
- [ ] **Krok 3:** `graphify update .` a commit `Stories: row in feed`.
