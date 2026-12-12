# Social Stories, fáze 4 (builder: nálepky): implementační plán

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Cíl:** Hráč přidá do Story nálepky: @hráč, #hashtag, lokalitu, čas, emoji, zápas, úspěch, osobní rekord a „Zahraj si se mnou“. Nálepky jde posunout, otočit, zvětšit i smazat jako text. Klepnutí v builderu přepne jejich vzhled (světlá, tmavá, průsvitná). Divák na ně v přehrávači klepne a otevře se profil, hashtag nebo karta zápasu či úspěchu.

**Architektura:**
- **Datový model.** `SocialStoryLayer.Content` dostane tři nové případy: `match`, `achievement` a `record`. Ostatní nálepky už fáze 2 umí přečíst i vykreslit a fáze 3 je umí nahrát (`uploadJSON`).
- **Vykreslení.** Nálepky kreslí stejný `StoryLayerView`, takže builder i přehrávač vidí totéž.
- **Klepnutí v přehrávači.** O tom, co klepnutí udělá, rozhoduje čistá funkce `StoryLayerAction`, kterou jde testovat. Přehrávač podle ní otevře odkaz, nebo sheet s kartou.
- **Výběr nálepek.** V builderu je to sheet `StoryStickerTray` s mřížkou druhů. Každý druh používá existující výběr ze Social: hledání hráčů, `SocialLocationPicker`, zápasy jako v typu Zápas a `SocialAchievementPicker`.

**Technologie:** SwiftUI (iOS 27), Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-11-social-stories-design.md`, konkrétně:
- Cíl 3, odrážky „Nálepky Dartiqo“, „Běžné nálepky“ a „Gesta“.
- „Model dat / Vrstvy“, „Fáze“ bod 4.

**Navazuje na:**
- **Fáze 1 (backend, neměnit).** `StoryLayers.php` validuje všech 10 typů:
  - Max 30 vrstev a max 10 nálepek Dartiqo (`match`, `achievement`, `record`, `playWithMe`).
  - `mention` nesmí být autor sám a musí jít o aktivního uživatele.
  - `hashtag` musí odpovídat `#([\p{L}\p{N}_]{1,40})` a ukládá se malými písmeny.
  - `emoji` musí být právě jeden grafém a ve `style` nemá `variant`.
  - `match` se validuje přes `SocialPayload::match`.
  - `achievement` má `source` `training|career`, `record` se validuje jako úspěch se `source: record`. Obojí prochází `AchievementType`.
- **Fáze 2.**
  - `StoryLayerView` kreslí `text`, `mention`, `hashtag`, `location`, `time`, `emoji` a `playWithMe`.
  - `StorySticker` je kapsle s variantou `light|dark|translucent`.
  - Přehrávač už na klepnutí otevírá `mention`, `hashtag` a `playWithMe`.
- **Fáze 3.**
  - Builder (`StoryBuilderModel`, `StoryBuilderView`): gesta vrstev, koš, přitahování.
  - `layerTap`: na textu otevře úpravu.
  - `SocialAPI.storyUpload` přečísluje `z`.

## Globální pravidla

**Repozitáře a příkazy (stejné jako ve fázi 3):**
- **App worktree:** `/Users/hajecek/Desktop/Apps/Dartiqo/.claude/worktrees/stories-builder-24h-9e30ce`.
- **Build:** `xcodebuild -project Dartiqo.xcodeproj -scheme Dartiqo -destination 'id=DB053693-2CCD-4278-B004-672790F8E07F' -derivedDataPath /private/tmp/claude-501/s/131297037343/scratchpad/dd build -quiet`.
- **Testy:** totéž s `test -parallel-testing-enabled NO -only-testing:DartiqoTests/<Suite>`. `xcodebuild` se na tomto stroji po testech může zaseknout. Výsledek se proto čte ze souhrnného řádku v logu a visící proces se ukončí podle PID.
- **Backend:** nic se do něj nepíše.

**Kód:**
- **Graf:** před čtením kódu se ptej grafu (`graphify query`). Po změnách spusť `graphify update .`. `graphify-out/` se necommituje.
- **Umístění souborů:**
  - Nálepky v builderu patří do `Dartiqo/Features/Social/Stories/Builder/`.
  - Vykreslení patří do `Dartiqo/Features/Social/Stories/StoryLayerViews.swift`, případně do nového `StoryStickerViews.swift` vedle něj, pokud by soubor přerostl 400 řádků.
  - Datový model patří do `Dartiqo/Data/Online/SocialStoriesAPI.swift`.
- **UI:**
  - Texty v UI jsou česky.
  - Barvy se berou jen z `Theme`.
  - Animace respektují `accessibilityReduceMotion`.
  - Haptika jde přes `.sensoryFeedback` jako v Social.
- **Rozměry nálepek** jsou v bodech plátna, na obrazovce se násobí `k` (`StoryCanvasMetrics`). Nové rozměry patří do `StoryCanvasMetrics`, ne do literálů.

**Rozhodnutí (moje):**
1. **Výchozí umístění nálepky:**
   - `x 0.5`, `y 0.5`, `scale 1`, `rotation 0`.
   - `z` je nejvyšší `z` + 1, varianta `light`.
   - Nová nálepka je vybraná (`selectedID`), ale nic se neotevře k úpravě.
2. **Klepnutí v builderu:**
   - Text otevře úpravu (fáze 3).
   - Nálepka kromě `emoji` přepne variantu v pořadí `light → dark → translucent → light`.
   - `emoji` na klepnutí nereaguje. Server mu variantu neukládá.
3. **Limity:**
   - Přidat nálepku nejde, když je ve Story 30 vrstev, nebo když už má 10 nálepek Dartiqo a jde o nálepku Dartiqo.
   - Tlačítko druhu je pak v mřížce vypnuté.
   - Text pod mřížkou zní „Story může mít nejvýš 30 prvků.“, nebo „Story může mít nejvýš 10 nálepek Dartiqo.“.
4. **Velikosti karet Dartiqo v bodech plátna:**
   - `match`: šířka 760.
   - `achievement` a `record`: šířka 680.
   - `playWithMe`: kapsle jako ostatní nálepky (`StorySticker`).
   - Karta `match` je **kompaktní karta nálepky**, ne celá `SocialMatchCardView`. Obsahuje:
     - název,
     - jména a skóre,
     - průměr vítěze, nejvyšší zavření a součet 180 (jen hodnoty, které karta má),
     - ikonu terče.
   - Karta úspěchu je kompaktní verze `SocialAchievementCard`: symbol, titulek, hodnota a štítek zdroje. Použije `achievement.symbol`, `tints` a `sourceLabel`.
   - Obě karty mají varianty jako `StorySticker`:
     - `light`: bílé pozadí, tmavý text.
     - `dark`: `Theme.cardInk`, bílý text.
     - `translucent`: `.ultraThinMaterial`, bílý text.
5. **Klepnutí v přehrávači:**
   - `match` otevře sheet s plnou `SocialMatchCardView`.
   - `achievement` a `record` otevřou sheet s plnou `SocialAchievementCard`.
   - Přehrávač je během sheetu pozastavený, stejně jako u seznamu diváků.
   - `location`, `time` a `emoji` na klepnutí nereagují.
6. **Výběr @hráče:**
   - Vyhledávací pole hledá 250 ms po posledním znaku přes `SocialAPI.searchUsers`, stejně jako `SocialMentionSuggestions`.
   - Ve výsledcích chybí přihlášený hráč (server by ho odmítl).
   - Prázdný dotaz ukáže „Napiš jméno hráče.“.
7. **#hashtag:**
   - Textové pole bez `#`.
   - Tlačítko „Přidat“ je aktivní, jen když `SocialStoryHashtag.normalized` vrátí hodnotu. Uloží se malými písmeny.
8. **Čas:** přidá se hned s `Date.now`. Zobrazení `HH:mm` už fáze 2 umí.
9. **Emoji:**
   - Mřížka 24 emoji.
   - Začíná sadou reakcí ze Social (`SocialReaction` nebo existující sada reakcí přehrávače). Zbytek doplní implementer z šipkových a sportovních emoji (🎯 🏆 🔥 💪 👑 🍀 😎 🙌 …).
   - Každé emoji je jeden grafém.
10. **Zápas:**
    - Seznam dohraných zápasů se stejným filtrem jako `SocialMatchForm.finishedMatches`.
    - Filtr se vytáhne do sdílené statické funkce `SocialMatchForm.finishedMatches(_ matches: [Match]) -> [Match]`, nekopíruje se.
    - Karta vznikne přes `SocialMatchCard(match:)`.
11. **Úspěch a rekord:**
    - Výběr je `SocialAchievementPicker` beze změny.
    - Vybraný `SocialAchievement` se `source == .record` vytvoří vrstvu `.record`, ostatní vytvoří `.achievement`.
12. **Zahraj si se mnou:** přidá se hned.
13. **Tlačítko nálepek:**
    - V horní liště builderu vedle „Aa“.
    - Ikona `face.smiling`, popisek pro VoiceOver „Přidat nálepku“.
    - Otevře `StoryStickerTray` jako sheet (`.presentationDetents([.medium, .large])`).

## Hlavní rizika pro uživatele (Review Focus)

1. **Server Story s nálepkou odmítne (422)** a hráč přijde o rozdělanou Story. Příčiny: zmínka sebe sama, neplatný hashtag, 11. nálepka Dartiqo, `variant` u emoji, chybný tvar zápasu nebo úspěchu.
   - Test `dartiqoUploadShapes` (Task 1) kontroluje tvary.
   - Testy `stickerLimits` a `hashtagRules` (Task 1, Task 3) kontrolují limity.
2. **Nálepka v builderu vypadá jinak než u diváka.** Obojí kreslí `StoryLayerView` se stejným `k`. Hlídá to ruční porovnání v Task 5.
3. **Starší data nebo nový typ od serveru rozbije řadu.** Nečitelná data zápasu či úspěchu musí dát `.unsupported`, ne chybu celé Story. Hlídá to test `badDartiqoDataIsUnsupported` (Task 1).
4. **Klepnutí na nálepku v přehrávači nedělá to, co má**, nebo přehrávač nezastaví. Hlídá to test `StoryLayerActionTests` (Task 2) a ruční ověření (Task 5).
5. **Klepnutí na nálepku v builderu ji místo přepnutí varianty začne táhnout**, nebo naopak. Gesto vrstvy má minimální vzdálenost z fáze 3. Hlídá to ruční ověření (Task 5).

---

### Task 1: Nálepky Dartiqo v datovém modelu, pravidla hashtagu

**Soubory:**
- Upravit: `Dartiqo/Data/Online/SocialStoriesAPI.swift`.
- Testy: `DartiqoTests/SocialStoryDecodeTests.swift`, `DartiqoTests/SocialStoryDraftTests.swift`, nový `DartiqoTests/SocialStoryHashtagTests.swift`.

**Rozhraní:**
```swift
// nové případy přímo v enum SocialStoryLayer.Content:
//   case match(SocialMatchCard)
//   case achievement(SocialAchievement)   // source .training | .career
//   case record(SocialAchievement)        // source .record
extension SocialStoryLayer {
    var isDartiqo: Bool { get }           // match, achievement, record, playWithMe
    var hasVariant: Bool { get }          // vše kromě text a emoji
}
nonisolated enum SocialStoryHashtag {
    /// Bez úvodního `#`, oříznuté, malými písmeny; nil, když neodpovídá `[\p{L}\p{N}_]{1,40}`.
    static func normalized(_ raw: String) -> String?
}
```
- **Čtení:**
  - `match`: `data` se dekóduje jako `SocialMatchCard`.
  - `achievement` a `record`: `data` se dekóduje jako `SocialAchievement`.
  - Nečitelná data dají `.unsupported("match")` atd. a nikdy nehodí chybu.
- **Upload (`uploadJSON`):**
  - `match`: `data` je JSON `SocialMatchCard`, stejné kódování jako `SocialAPI.createFields`.
  - `achievement` a `record`: `data` je JSON `SocialAchievement`.
  - `emoji`: pošle prázdný `style` (bez `variant`). Oprav to, pokud dnes `variant` posílá.

- [ ] **Krok 1: Napiš padající testy.**
  - `SocialStoryDecodeTests`:
    - `decodesDartiqoStickers`: vrstvy `match` (karta se dvěma hráči), `achievement` (`source: training`) a `record` (`source: record`) se přečtou do nových případů se správnými hodnotami.
    - `badDartiqoDataIsUnsupported`: `match` s `data: {"players": 5}` dá `.unsupported`. Ostatní vrstvy Story zůstanou.
  - `SocialStoryDraftTests`:
    - `dartiqoUploadShapes`:
      - `match` vrstva dá `type: "match"` a `data.players` jako pole.
      - `record` dá `type: "record"` a `data.source == "record"`.
      - Obě mají `style.variant`.
    - `emojiHasNoVariant`: `emoji` vrstva dá `style` bez klíče `variant`.
    - `isDartiqoFlags`:
      - `isDartiqo` je true pro match, achievement, record a playWithMe, jinak false.
      - `hasVariant` je false pro text a emoji.
  - `SocialStoryHashtagTests` (`hashtagRules`):
    - `"#Darts"` → `"darts"`.
    - `"šipky_2026"` → `"šipky_2026"`.
    - `"a b"` → nil.
    - `""` → nil.
    - 41 znaků → nil.
    - `"180!"` → nil.
- [ ] **Krok 2:** Spusť suity. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj.
- [ ] **Krok 4:** Spusť suity, `SocialStoriesModelTests` (PASS) a celý build.
- [ ] **Krok 5:** Commit `Stories: Dartiqo sticker layers and hashtag rules`.

### Task 2: Vykreslení nálepek Dartiqo a klepnutí v přehrávači

**Soubory:**
- Upravit: `StoryLayerViews.swift` (případně vytvořit `StoryStickerViews.swift`), `StoryCanvas.swift` (`StoryCanvasMetrics`), `SocialStoryPlayerView.swift`.
- Vytvořit: `Dartiqo/Features/Social/Stories/StoryLayerAction.swift`.
- Test: `DartiqoTests/StoryLayerActionTests.swift`.

**Rozhraní:**
```swift
nonisolated enum StoryLayerAction: Equatable {
    case open(SocialLink)
    case showMatch(SocialMatchCard)
    case showAchievement(SocialAchievement)
    case none
    static func of(_ layer: SocialStoryLayer, authorPublicId: String) -> StoryLayerAction
}
// StoryCanvasMetrics
static let matchCardWidth: CGFloat = 760
static let achievementCardWidth: CGFloat = 680
```

**Pohled:**
- `StoryLayerView` kreslí `match`, `achievement` a `record` podle rozhodnutí 4. Všechny rozměry jsou × `k`.
- Karty mají `accessibilityLabel`:
  - Zápas: `SocialMatchCard.accessibilitySummary`, pokud existuje, jinak název a skóre.
  - Úspěch: `achievement.accessibilitySummary`.
- Přehrávač:
  - Nahradí vlastní `switch` v `tapped(_:in:)` voláním `StoryLayerAction.of`.
  - Pro `.showMatch` a `.showAchievement` otevře sheet s plnou kartou.
  - Během sheetu je pozastavený. Pauza se přidá do stejné množiny důvodů pauzy jako seznam diváků.
  - Sheet má nahoře křížek „Zavřít“.

- [ ] **Krok 1: Napiš padající testy** `StoryLayerActionTests`:
  - `mentionOpensUser`: `mention(publicId: "u1")` → `.open(.user("u1"))`.
  - `hashtagOpensTag`.
  - `playWithMeOpensAuthor`: → `.open(.user(authorPublicId))`.
  - `matchShowsCard`, `achievementShowsCard`, `recordShowsCard`.
  - `othersDoNothing`: `text`, `location`, `time`, `emoji` a `unsupported` → `.none`.
- [ ] **Krok 2:** Spusť suitu. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj. Přidej `#Preview` se všemi nálepkami na přechodu.
- [ ] **Krok 4:** Testy `StoryLayerActionTests`, `StoryPlaybackTests` a `StoryCanvasGeometryTests` (PASS) a celý build.
- [ ] **Krok 5:** Commit `Stories: Dartiqo sticker cards and tap actions in player`.

### Task 3: Nálepky v modelu builderu

**Soubory:**
- Upravit: `Dartiqo/Features/Social/Stories/Builder/StoryBuilderModel.swift`.
- Test: `DartiqoTests/StoryBuilderStickerTests.swift`.

**Rozhraní:**
```swift
static let maxDartiqo = 10
enum StickerBlock: Equatable { case layers, dartiqo }      // proč nejde přidat
func stickerBlock(for content: SocialStoryLayer.Content) -> StickerBlock?   // nil = jde přidat
@discardableResult func addSticker(_ content: SocialStoryLayer.Content) -> Bool   // rozhodnutí 1 a 3; text sem nepatří
func cycleVariant(_ id: String)                              // rozhodnutí 2
func tapLayer(_ id: String)                                  // text → beginEditing, nálepka → cycleVariant
```

- [ ] **Krok 1: Napiš padající testy** `StoryBuilderStickerTests`:
  - `addStickerDefaults`:
    - `addSticker(.hashtag("darts"))` dá vrstvu s `x 0.5`, `y 0.5`, `scale 1`, `rotation 0` a `variant .light`.
    - `z` je o 1 vyšší než dosavadní maximum.
    - `selectedID` je id nové vrstvy a `editingID == nil`.
  - `stickerLimits`:
    - Po 10 nálepkách Dartiqo vrátí 11. `addSticker(.playWithMe)` false.
    - `stickerBlock(for: .playWithMe) == .dartiqo`.
    - `addSticker(.emoji("🎯"))` pořád projde.
    - Při 30 vrstvách je `stickerBlock(for: .emoji("🎯")) == .layers`.
  - `cycleVariantOrder`: `light → dark → translucent → light`.
  - `emojiIgnoresTap`: `tapLayer` na emoji variantu nezmění.
  - `tapTextEdits`: `tapLayer` na text nastaví `editingID`.
- [ ] **Krok 2:** Spusť suitu. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj. `layerTap` v `StoryBuilderView` přesměruj na `tapLayer`.
- [ ] **Krok 4:** Testy `StoryBuilderStickerTests`, `StoryBuilderTextTests` a `StoryBuilderModelTests` (PASS) a celý build.
- [ ] **Krok 5:** Commit `Stories: sticker layers in builder model`.

### Task 4: Výběr nálepek (`StoryStickerTray`)

**Soubory:**
- Vytvořit: `Dartiqo/Features/Social/Stories/Builder/StoryStickerTray.swift`.
- Upravit:
  - `StoryBuilderView.swift`: tlačítko podle rozhodnutí 13.
  - `Dartiqo/Features/Social/PostTypes/Match/SocialMatchForm.swift`: vytáhnout `finishedMatches(_:)` podle rozhodnutí 10.
- Test: `DartiqoTests/StoryStickerTrayTests.swift`.

**Rozhraní:**
```swift
struct StoryStickerTray: View {
    init(model: StoryBuilderModel, onDone: @escaping () -> Void)
}
nonisolated enum StoryStickerKind: CaseIterable, Identifiable {
    case mention, hashtag, location, time, emoji, match, achievement, playWithMe
    var title: String { get }       // „Hráč“, „Hashtag“, „Místo“, „Čas“, „Emoji“, „Zápas“, „Úspěch“, „Zahraj si se mnou“
    var icon: String { get }        // SF Symbols
    var isDartiqo: Bool { get }     // match, achievement, playWithMe
}
static let storyEmoji: [String]     // 24 emoji, rozhodnutí 9
```
- **Mřížka druhů:**
  - 4 sloupce.
  - Vypnutý druh podle `model.stickerBlock` má pod mřížkou text podle rozhodnutí 3.
  - Za blok Dartiqo se považuje případ `.playWithMe`.
- **Druhy bez výběru.** `time` a `playWithMe` se přidají hned a sheet se zavře.
- **Druhy s výběrem.** Ostatní druhy otevřou svůj výběr ve stejném sheetu (`NavigationStack`, šipka zpět):
  - @hráč: rozhodnutí 6.
  - #hashtag: rozhodnutí 7.
  - Místo: `SocialLocationPicker`, jeho `onPick` přidá vrstvu.
  - Emoji: mřížka `storyEmoji`.
  - Zápas: rozhodnutí 10. Prázdný seznam ukáže „Zatím nemáš dohraný zápas. Po zápase ho tu najdeš.“.
  - Úspěch: rozhodnutí 11.
- **Po přidání** se sheet zavře a nálepka je vybraná uprostřed plátna.

- [ ] **Krok 1: Napiš padající testy** `StoryStickerTrayTests`:
  - `emojiAreSingleGraphemes`: `storyEmoji` má 24 položek, každá má `count == 1` a žádná se neopakuje.
  - `kindFlags`: `isDartiqo` je true právě pro `match`, `achievement` a `playWithMe`. Všech 8 druhů má neprázdný `title` i `icon`.
  - `finishedMatchesFilter`: `SocialMatchForm.finishedMatches` vyřadí nedohraný zápas a zápas 0 : 0 a vrátí nejvýš 30 zápasů.
- [ ] **Krok 2:** Spusť suitu. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj tray, tlačítko v builderu a sdílený filtr zápasů. `SocialMatchForm` musí dál fungovat stejně.
- [ ] **Krok 4:** Testy `StoryStickerTrayTests` a `StoryBuilderStickerTests` (PASS) a celý build.
- [ ] **Krok 5:** Commit `Stories: sticker tray with pickers`.

### Task 5: Ruční ověření a úklid

**Soubory:** jen opravy chyb nalezených při ověření.

- [ ] **Krok 1:** Celý build a všechny Story suity do PASS.
  - Fáze 2: `SocialStoryDecodeTests`, `SocialStoriesModelTests`, `StoryCanvasGeometryTests`, `StoryPlaybackTests`.
  - Fáze 3: `SocialStoryDraftTests`, `SocialStoriesUploadTests`, `StoryPhotoCropTests`, `StoryBuilderModelTests`, `StoryBuilderTextTests`, `StoryLayerTransformTests`.
  - Fáze 4: `SocialStoryHashtagTests`, `StoryLayerActionTests`, `StoryBuilderStickerTests`, `StoryStickerTrayTests`.
- [ ] **Krok 2: Ruční ověření** na simulátoru proti lokálnímu backendu.
  - Postup je stejný jako v Task 6 fáze 3.
  - Testovací účty patří jen do lokální DB a nesmí se sahat na existující účty.
  - Ověř:
    1. Story se všemi 9 druhy nálepek se nahraje bez chyby. Kontrola: `SELECT layers FROM social_stories` pro testovací účet.
    2. **Varianty.** Klepnutí na nálepku v builderu přepne variantu. Emoji se nezmění. Tažení nálepku posune a nepřepne ji.
    3. **Limit Dartiqo.** 11. nálepka Dartiqo nejde přidat a ukáže se text limitu.
    4. **Klepnutí v přehrávači:**
       - @hráč otevře profil.
       - #hashtag otevře feed hashtagu.
       - Zápas a úspěch otevřou kartu.
       - Zahraj si se mnou otevře profil autora.
       - Během karty se přehrávač zastaví, po zavření pokračuje.
    5. **Shoda builder ↔ přehrávač.** Nálepky sedí na stejném místě a mají stejnou velikost. Porovnej screenshoty.
    6. **Hashtag.** S `#` a mezerou nejde přidat. „Šipky“ se uloží jako `šipky`.
  - Screenshoty ulož do `/private/tmp/claude-501/s/131297037343/scratchpad/stories-phase4/`. Testovací data a server ukliď.
- [ ] **Krok 3:** `graphify update .` a commit `Stories: sticker check fixes` (jen když byly opravy).
