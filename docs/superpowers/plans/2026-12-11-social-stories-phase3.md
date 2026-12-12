# Social Stories, fáze 3 (builder: pozadí a text): implementační plán

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Cíl:** Hráč klepne na svoji fotku v řadě Stories, složí Story a klepne na „Sdílet“. Story může mít pozadí (fotka, video do 15 s nebo barevný přechod) a libovolně textových vrstev, které jde upravit, posunout, otočit, zvětšit i smazat. Builder se hned zavře a Story se nahraje na pozadí s průběhem ve vlastním kroužku.

**Architektura:**
- Builder skládá `SocialStoryDraft`, tedy pozadí a pole `SocialStoryLayer` (stejný typ, jaký přehrávač dostává ze serveru).
- **Pozadí builderu** kreslí `StoryCanvas` z fáze 2 (nový případ `.local`).
- **Vrstvy** jsou umístěné stejnou funkcí `storyPlacement` jako v přehrávači, takže autor a divák vidí totéž.
- **Fotka se ořízne už v telefonu** na 1080 × 1920 podle posunu a přiblížení, takže server nepotřebuje nové pole.
- **Video se zkrátí** na prvních 15 s.
- **Nahrávání** běží v `SocialStoriesModel` se stejným UUID pro opakování. Řada podle jeho stavu kreslí průběh nebo chybu.

**Technologie:** SwiftUI (iOS 27), PhotosUI, AVFoundation, UIKit (`UIImagePickerController` pro kameru), Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-11-social-stories-design.md` (Cíl 1 vlastní kroužek a nahrávání, Cíl 3 builder bez nálepek, Fáze 3).

**Navazuje na:**
- Fáze 1 (backend): `POST api/v1/social/stories/{uuid}`.
- Fáze 2 (app): `SocialStoriesAPI.swift`, `SocialStoriesModel`, `StoryCanvas`, `StoryLayerView`, `SocialStoryRow`, přehrávač.
- Uživatel v chatu chtěl, aby řada byla vidět vždy a aby klepnutí na vlastní fotku otevřelo přidání Story. Fáze 2 proto kreslí vlastní kroužek s „+“ vždy a `onCreate` nechává `nil`. Tato fáze ho zapojí.

## Globální pravidla

**Repozitáře a příkazy:** stejné jako ve fázi 2.
- App worktree: `/Users/hajecek/Desktop/Apps/Dartiqo/.claude/worktrees/stories-builder-24h-9e30ce`.
- Build: `xcodebuild -project Dartiqo.xcodeproj -scheme Dartiqo -destination 'id=DB053693-2CCD-4278-B004-672790F8E07F' -derivedDataPath /private/tmp/claude-501/s/131297037343/scratchpad/dd build -quiet`.
- Testy: totéž s `test -only-testing:DartiqoTests/<Suite>`.
- Do backendu se nic nepíše.

**Kód:**
- Před čtením kódu se ptej grafu (`graphify query`). Po změnách spusť `graphify update .`. `graphify-out/` se necommituje.
- Soubory jdou do `Dartiqo/Features/Social/Stories/Builder/`, API do `Dartiqo/Data/Online/SocialStoriesAPI.swift`.
- Texty v UI jsou česky, barvy jen z `Theme`, animace respektují `accessibilityReduceMotion`, haptika přes existující vzor v Social.

**Vytvoření Story na serveru (fáze 1, neměnit):**
- Volání: `POST api/v1/social/stories/{uuid}`, multipart.
- Pole:
  - `background` = `photo|video|gradient`.
  - `gradient` (klíč, jen u gradientu).
  - `durationMs`, `width`, `height` (jen u videa; 1–15 000 ms).
  - `layers` (JSON řetězec pole vrstev).
  - `audience` = `everyone|friends`.
- Soubory:
  - `media` (JPEG nebo MP4) u fotky a videa.
  - `poster` (JPEG) u videa.
  - U gradientu žádné soubory.
- Odpověď je `{ok, story}` ve stejném tvaru jako Story v řadě.
- Stejné UUID poslané znovu vrátí už uloženou Story (idempotence).
- Chyby přicházejí jako `{ok:false, message}` se stavem 413/422/429. `message` se ukáže uživateli.
- Tvar vrstvy pro upload:
  - Obecně: `{id, type, v: 1, x, y, scale, rotation, z, style, data}`.
  - Text: `data {text}` (1–500 znaků po oříznutí) a `style {font, color "#RRGGBB", background, align, size 16–200, width 200–1000}`.
- Limity: max 30 vrstev, max 30 aktivních Stories na autora.

**Rozhodnutí (moje):**
1. **Ořez fotky v telefonu.** Výsledek je JPEG 1080 × 1920, kvalita 0.85, posun a přiblížení podle builderu. Přiblížení je 1–4 (1 = výplň plátna). Posun se omezí tak, aby fotka vždy celé plátno vyplnila. Server ani přehrávač se nemění.
2. **Video:** prvních 15 s (`timeRange`), export 1280×720 jako ve `SocialMediaPrep.video`. Když je výsledek nad 30 MB, přijde na řadu `SocialVideoTranscoder`. Poster je první snímek. Video se v builderu nedá posouvat ani přibližovat, vyplní plátno na střed. V builderu hraje ztlumené ve smyčce.
3. **Výchozí text:**
   - Font `classic`, barva `#FFFFFF`, podklad `none`, zarovnání `center`.
   - Velikost 64, šířka zalomení 800 (v bodech plátna; i s podkladem se vejde do viditelné části plátna na nejužším iPhonu).
   - Pozice `x 0.5, y 0.4`, `scale 1`, `rotation 0`.
   - `z` = nejvyšší `z` + 1. Dotknutá vrstva jde nahoru (z = max + 1). Hodnoty se před odesláním přečíslují na 0…n-1, aby zůstaly v rozsahu 0–99.
4. **Paleta textu:** `Theme.storyTextColors` s 10 hex řetězci. Bílá, černá a `Theme.brand` jako hex jsou povinné, zbytek volí implementer.
5. **Velikost písma:** svislý posuvník vlevo při úpravě textu, rozsah 32–160.
6. **Přitahování ke středu:** `x` nebo `y` do vzdálenosti 0.015 od 0.5 se přitáhne na 0.5 a ukáže se vodítko. Haptika zazní jen při vstupu do přitažení.
7. **Koš:**
   - Během tažení vrstvy se dole uprostřed objeví kruh o průměru 64 bodů.
   - Když je prst do 44 bodů od jeho středu, koš se zvětší a zazní haptika.
   - Puštění v koši vrstvu smaže.
8. **Zavření s obsahem:** zeptá se přes `SocialConfirmModal(icon: "trash", title: "Zahodit Story?", message: "Rozdělaná Story se neuloží.", confirm: "Zahodit")`. Koncepty Stories se neukládají.
9. **Nahrávání:** v řadě je vždy nejvýš jedno nahrávání. Builder během nahrávání otevřít jde, ale „Sdílet“ je vypnuté s textem „Počkej, až se nahraje předchozí Story.“
10. **Kamera:** `UIImagePickerController` (fotka i video, `videoMaximumDuration = 15`). Tlačítko se ukáže jen při `isSourceTypeAvailable(.camera)`. Na simulátoru tedy chybí.

## Hlavní rizika pro uživatele (Review Focus)

1. **Text v builderu se zalomí jinak než u diváka.** Builder musí kreslit vrstvy přes `StoryLayerView` a `storyPlacement` ve stejné `StoryCanvasGeometry`. Hlídá to test `placementMatchesCanvas` (Task 3) a ruční porovnání builder ↔ přehrávač (Task 6).
2. **Ořez fotky ukáže jiný výřez, než hráč viděl.** Hlídají to testy `StoryPhotoCropTests` (Task 2).
3. **Nahrávání selže (síť, limit 30 Stories).** Kroužek zčervená, zpráva serveru se ukáže a „Zkusit znovu“ pošle stejné UUID, takže nevznikne dvojitá Story. Hlídají to testy `uploadFailsAndRetriesWithSameID` a `uploadSuccessAddsMyStory` (Task 1).
4. **Prázdná textová vrstva nebo text nad 500 znaků.** Prázdná se po ukončení úprav sama smaže, delší text nejde napsat. Hlídá to test `emptyTextIsDropped` (Task 4).
5. **Vrstva tažená mimo plátno nebo nekonečné zvětšení.** `x`, `y` se omezí na 0–1, `scale` na 0.3–4, `rotation` se normalizuje do ±π. Hlídají to testy `StoryLayerTransformTests` (Task 5).

---

### Task 1: Koncept Story, upload API a stav nahrávání

**Soubory:**
- Upravit: `Dartiqo/Data/Online/SocialStoriesAPI.swift`.
- Upravit: `Dartiqo/Data/Online/SocialAPI.swift`. `multipart(...)` změní `private` na internal, nic jiného.
- Upravit: `Dartiqo/Features/Social/Stories/SocialStoriesModel.swift`.
- Testy: `DartiqoTests/SocialStoryDraftTests.swift`, `DartiqoTests/SocialStoriesUploadTests.swift`.

**Rozhraní:**
```swift
nonisolated enum SocialStoryDraftBackground: Equatable, Sendable {
    case gradient(String)
    case photo(Data)                                   // JPEG 1080×1920 (už oříznutý)
    case video(URL, durationMs: Int, poster: Data)     // ≤ 15 000 ms
}
nonisolated struct SocialStoryDraft: Equatable, Sendable {
    var background: SocialStoryDraftBackground
    var layers: [SocialStoryLayer]
    var audience: SocialAudience      // .everyone | .friends (.me se nepoužívá)
}
extension SocialStoryLayer {
    /// Tvar pro upload; nil pro .unsupported (do uploadu nejde).
    var uploadJSON: [String: Any]? { get }
}
extension SocialAPI {
    /// Pole a soubory multipartu, testovatelné bez sítě. z se přečísluje na 0…n-1 podle pořadí z.
    nonisolated static func storyUpload(_ draft: SocialStoryDraft) throws -> (fields: [(String, String)], files: [MultipartFile])
    func createStory(id: UUID, draft: SocialStoryDraft, progress: (@Sendable (Double) -> Void)?) async throws -> SocialStory
}
// SocialStoriesModel
enum StoryUpload: Equatable { case sending(Double), failed(String) }
private(set) var upload: StoryUpload?
init(authors: [SocialStoryTrayAuthor], uploader: @escaping StoryUploader)   // testovací
typealias StoryUploader = @MainActor (UUID, SocialStoryDraft, @escaping @Sendable (Double) -> Void) async throws -> SocialStory
func share(_ draft: SocialStoryDraft)     // vytvoří UUID, spustí nahrávání; při běžícím nahrávání nic
func retryUpload()                        // jen ve stavu .failed, stejné UUID a koncept
func dismissFailedUpload()                // zahodí koncept, upload = nil
func insertMine(_ story: SocialStory)     // přidá na konec mých Stories (autor vznikne, když chybí), pořadí řady: já první
```
- Výchozí `uploader` volá `SocialAPI()?.createStory`. Bez přihlášení vyhodí `APIError.unauthorized("Přihlas se k účtu Dartiqo.")`.
- Po úspěchu se zavolá `insertMine`, `upload` se nastaví na `nil` a smaže se dočasný soubor videa.
- Po chybě je `upload = .failed(error.localizedDescription)` a koncept i UUID zůstanou.
- Průběh se zapisuje na hlavním vlákně.
- Video koncept se po `dismissFailedUpload` také smaže z disku.

- [ ] **Krok 1: Napiš padající testy.**
  - `SocialStoryDraftTests`:
    - `textLayerUploadJSON`: textová vrstva se všemi styly dá přesně klíče `id, type:"text", v:1, x, y, scale, rotation, z, style{font,color,background,align,size,width}, data{text}`.
    - `gradientFields`:
      - `storyUpload` pro `.gradient("ocean")` dá pole `background=gradient`, `gradient=ocean`, `audience=friends` a `layers` jako platný JSON pole.
      - Žádné soubory.
      - `z` dvou vrstev se 7 a 40 se přečísluje na 0 a 1.
    - `photoFields`: pole `background=photo`, jeden soubor `media` `image/jpeg`, žádné `gradient` ani `durationMs`.
    - `videoFields`: pole `background=video`, `durationMs=12000`, `width` a `height` z posteru. Soubory `media` (`video/mp4`, `.file`) a `poster`.
    - `unsupportedLayerSkipped`: vrstva `.unsupported` do `layers` nejde.
  - `SocialStoriesUploadTests` (s falešným `uploader`):
    - `uploadSuccessAddsMyStory`:
      - `share` volá uploader. Ten nahlásí průběh 0.5, pak `upload == .sending(0.5)`.
      - Po vrácení Story je `upload == nil` a `myAuthor?.stories.last?.id` je id nové Story.
      - Můj autor je v `authors` první.
    - `uploadFailsAndRetriesWithSameID`:
      - Uploader poprvé vyhodí chybu se zprávou „Najednou můžeš mít nejvýš 30 Stories.“, pak je `upload == .failed(ta zpráva)`.
      - `retryUpload` zavolá uploader znovu se **stejným** UUID a stejným konceptem.
    - `secondShareWhileSendingIgnored`: druhý `share` během `.sending` uploader nezavolá.
- [ ] **Krok 2:** Spusť obě suity. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj. `createStory` použije `multipart(...)`, dekóduje `{story}` a průběh předává dál.
- [ ] **Krok 4:** Spusť obě suity, `SocialStoriesModelTests` (PASS) a celý build.
- [ ] **Krok 5:** Commit `Stories: draft, upload API and upload state`.

### Task 2: Příprava médií (ořez fotky, zkrácení videa)

**Soubory:**
- Vytvořit: `Dartiqo/Features/Social/Stories/Builder/StoryMediaPrep.swift`.
- Test: `DartiqoTests/StoryPhotoCropTests.swift`.

**Rozhraní:**
```swift
nonisolated struct StoryPhotoFraming: Equatable, Sendable {
    var zoom: Double = 1          // 1–4, 1 = fotka přesně vyplní plátno (aspect fill)
    var offset: CGSize = .zero    // posun středu fotky v bodech plátna (1080×1920)
    /// Omezí zoom na 1–4 a offset tak, aby fotka plátno vždy celé pokryla.
    func clamped(imageSize: CGSize) -> StoryPhotoFraming
    /// Obdélník fotky v souřadnicích plátna 1080×1920 (kam se fotka nakreslí).
    func drawRect(imageSize: CGSize) -> CGRect
}
nonisolated enum StoryMediaPrep {
    enum Failure: Error, Equatable { case failed, tooBig }
    static let maxVideoSeconds: Double = 15
    @concurrent static func photo(_ image: UIImage, framing: StoryPhotoFraming) async -> Data?   // JPEG 1080×1920, 0.85
    /// Prvních 15 s, mp4, poster z 0 s, durationMs = min(délka, 15 000). Zdroj smaže.
    @concurrent static func video(_ source: URL) async throws(Failure) -> SocialStoryDraftBackground
}
```
- `drawRect`: základní měřítko je `max(1080/w, 1920/h) * zoom` a fotka se vystředí plus `offset`.
- Video použije stejný postup jako `SocialMediaPrep.video` (`Dartiqo/Features/Social/PostTypes/Post/SocialMediaStrip.swift`), jen s `timeRange` 0–15 s. Sdílená část se vytáhne do pomocné funkce, nekopíruje se.

- [ ] **Krok 1: Napiš padající testy** `StoryPhotoCropTests`:
  - `fillsCanvasAtZoomOne`: fotka 1000×1000 a výchozí framing dají `drawRect == CGRect(x: -420, y: 0, width: 1920, height: 1920)`.
  - `zoomScalesAroundCenter`: fotka 1080×1920 se `zoom 2` dá `CGRect(x: -540, y: -960, width: 2160, height: 3840)`.
  - `offsetIsClamped`: fotka 1080×1920, `zoom 2`, `offset (5000, 0)` dají po `clamped` `offset.width == 540`, takže levý okraj je 0.
  - `zoomIsClamped`: `zoom 0.5` se omezí na 1, `zoom 9` na 4.
  - `photoRendersCanvasSize`: `photo(UIImage 300×300, framing: .init())` dá JPEG, jehož `SocialAPI.imageSize` je `(1080, 1920)`.
- [ ] **Krok 2:** Spusť suitu. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj.
- [ ] **Krok 4:** Testy (PASS) a celý build.
- [ ] **Krok 5:** Commit `Stories: photo crop and 15 s video prep`.

### Task 3: Kostra builderu, pozadí a sdílení

**Soubory:**
- Vytvořit: `Dartiqo/Features/Social/Stories/Builder/StoryBuilderModel.swift`.
- Vytvořit: `Dartiqo/Features/Social/Stories/Builder/StoryBuilderView.swift`.
- Vytvořit: `Dartiqo/Features/Social/Stories/Builder/StoryCameraPicker.swift`.
- Upravit: `Dartiqo/Features/Social/Stories/StoryCanvas.swift`:
  - Přidat `StoryBackgroundSource.local(StoryLocalBackground)`.
  - Vytáhnout umístění vrstvy do `extension View { func storyPlacement(_ layer: SocialStoryLayer, in geometry: StoryCanvasGeometry) -> some View }` (rotace, měřítko, pozice) a použít ho i ve `StoryCanvas`.
- Test: `DartiqoTests/StoryBuilderModelTests.swift`.

**Rozhraní:**
```swift
enum StoryLocalBackground: Equatable {
    case gradient(String)
    case photo(UIImage, StoryPhotoFraming)   // kreslí drawRect × k, ořízne plátnem
    case video(URL)                          // ztlumené, ve smyčce, vyplní plátno
}
@MainActor @Observable final class StoryBuilderModel {
    var background: StoryLocalBackground = .gradient("dusk")
    var layers: [SocialStoryLayer] = []
    var selectedID: String?
    var audience: SocialAudience = .everyone
    var preparing: Bool                       // běží příprava média
    var problem: String?                      // chyba přípravy média k zobrazení
    var hasContent: Bool { get }              // vrstva nebo jiné pozadí než výchozí přechod
    var canShare: Bool { get }                // !preparing
    func setPhoto(_ image: UIImage)           // framing .init()
    func setVideo(_ source: URL) async        // přes StoryMediaPrep.video; chyba → problem „Video se nepodařilo připravit.“ / „Video je moc velké (max. 30 MB).“
    func makeDraft() async -> SocialStoryDraft?   // fotka přes StoryMediaPrep.photo; nil = nepodařilo se
}
struct StoryBuilderView: View {
    init(stories: SocialStoriesModel)
}
```

**Pohled:**
- Celoobrazovkový černý. Plátno je `StoryCanvas(background: .local(model.background), layers: [])` a nad ním ve stejné geometrii vrstvy (`StoryLayerView` + `storyPlacement`).
- Fotka v pozadí jde posunout jedním prstem a přiblížit dvěma, když není vybraná žádná vrstva. Mění se `StoryPhotoFraming` přes `clamped`.
- **Nahoře:**
  - Vlevo křížek, který zavírá s potvrzením podle rozhodnutí 8.
  - Vpravo „Aa“ (přidá text, Task 4) a výběr viditelnosti („Všichni“ / „Přátelé“, menu).
- **Dole:**
  - Vodorovný pás přechodů (8 klíčů z `Theme.storyGradients`, kolečka 36 bodů).
  - Tlačítko galerie: `PhotosPicker` s `matching: .any(of: [.images, .videos])`. Video přes `SocialPickedMovie`, fotka přes `loadTransferable(Data)` → `UIImage`.
  - Tlačítko kamery podle rozhodnutí 10.
  - Vpravo „Sdílet“ (`Theme.brand`). Při `preparing` je místo něj spinner.
- **Sdílet:**
  - `await model.makeDraft()`. Při chybě se ukáže text „Story se nepodařilo připravit.“
  - Pak `stories.share(draft)` a `dismiss()` hned. Rozhodnutí 9: když `stories.upload == .sending`, tlačítko je vypnuté s textem.
- Výchozí viditelnost se při otevření načte z `SocialAPI.privacySettings()` stejně jako v `SocialComposerView.loadDefaultAudience`. Hodnota `.me` se převede na `.friends`.

- [ ] **Krok 1: Napiš padající testy** `StoryBuilderModelTests`:
  - `startsWithGradient`: nový model má pozadí `.gradient("dusk")`, `hasContent == false` a `canShare == true`.
  - `gradientDraft`: `makeDraft()` po výběru přechodu `ocean` dá `.gradient("ocean")`, prázdné vrstvy a audience `.everyone`.
  - `photoDraftIsCanvasSized`: `setPhoto(UIImage 200×400)` a `makeDraft()` dají `.photo(data)` s `imageSize == (1080, 1920)`. Pak `hasContent == true`.
  - `placementMatchesCanvas`:
    - Pro vrstvu s `x 0.25, y 0.75, scale 2, rotation 0` a geometrii 540×960 je střed `storyPlacement` `(135, 720)`.
    - Test vypočte stejnou funkci, kterou používá `StoryCanvas` (vytáhni čistou `StoryCanvasGeometry.center(of:)`).
- [ ] **Krok 2:** Spusť suitu. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj model, `.local` pozadí, `storyPlacement` a pohled. Přidej `#Preview` s přechodem.
- [ ] **Krok 4:** Testy `StoryBuilderModelTests` a `StoryCanvasGeometryTests` (PASS) a celý build.
- [ ] **Krok 5:** Commit `Stories: builder with backgrounds and share`.

### Task 4: Textové vrstvy a jejich úprava

**Soubory:**
- Vytvořit: `Dartiqo/Features/Social/Stories/Builder/StoryTextEditor.swift`.
- Upravit: `StoryBuilderModel.swift`, `StoryBuilderView.swift`, `Dartiqo/Design/Theme.swift` (`storyTextColors`).
- Test: `DartiqoTests/StoryBuilderTextTests.swift`.

**Rozhraní (`StoryBuilderModel`):**
```swift
var editingID: String?                         // právě upravovaná textová vrstva
func addText()                                 // nová vrstva s výchozím stylem (rozhodnutí 3), vybraná a v úpravě; nad 30 vrstev nic
func updateText(_ id: String, _ change: (inout SocialStoryText) -> Void)  // text oříznutý na 500 znaků
func finishEditing()                           // prázdný (po trim) text vrstvu smaže; editingID = nil
func beginEditing(_ id: String)                // klepnutí na text
func bringToFront(_ id: String)                // z = max + 1
static let maxLayers = 30
static let maxText = 500
```

**Úprava textu:**
- Plátno ztmavne (`black.opacity(0.45)`) a upravovaná vrstva se schová, místo ní je uprostřed vícerádkové `TextField` (`axis: .vertical`) s fokusem.
- Pole má stejný font, barvu, podklad a zarovnání jako výsledná vrstva. Velikost je `size * k`, šířka `width * k`.
- **Nahoře:**
  - Tlačítko zarovnání (cyklus vlevo → střed → vpravo, ikona podle stavu).
  - Tlačítko podkladu (cyklus none → solid → translucent).
  - „Hotovo“.
- **Nad klávesnicí:**
  - Řada 5 fontů jako kapsle s náhledem písma a názvy „Klasik“, „Tučné“, „Mono“, „Patkové“, „Oblé“.
  - Řada barev z `Theme.storyTextColors`. Vybraná barva má bílý prstenec.
- **Vlevo:** svislý posuvník velikosti 32–160 (rozhodnutí 5).
- Klepnutí mimo pole nebo na „Hotovo“ zavolá `finishEditing()`.
- Klepnutí na hotovou textovou vrstvu zavolá `beginEditing`.

- [ ] **Krok 1: Napiš padající testy** `StoryBuilderTextTests`:
  - `addTextDefaults`:
    - `addText()` vytvoří vrstvu `.text` s fontem `.classic`, barvou `#FFFFFF`, podkladem `.none` a zarovnáním `.center`.
    - Velikost 64, šířka 800, `x 0.5`, `y 0.4`.
    - `editingID` je id nové vrstvy.
  - `emptyTextIsDropped`: `addText()`, `updateText` na `"   "` a `finishEditing()` dají `layers.isEmpty` a `editingID == nil`.
  - `textIsCappedAt500`: 600 znaků se uloží jako 500.
  - `layerLimit`: po 30× `addText` a vyplnění textu nepřidá 31. volání nic.
  - `bringToFrontRaisesZ`: dvě vrstvy, `bringToFront(první)` dá první vrstvě nejvyšší `z`.
- [ ] **Krok 2:** Spusť suitu. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj model, editor a `Theme.storyTextColors`.
- [ ] **Krok 4:** Testy (PASS) a celý build.
- [ ] **Krok 5:** Commit `Stories: text layers with full styling`.

### Task 5: Gesta vrstev, přitahování a koš

**Soubory:**
- Vytvořit: `Dartiqo/Features/Social/Stories/Builder/StoryLayerTransform.swift` (čistá logika).
- Upravit: `StoryBuilderView.swift`, `StoryBuilderModel.swift`.
- Test: `DartiqoTests/StoryLayerTransformTests.swift`.

**Rozhraní:**
```swift
nonisolated enum StoryLayerTransform {
    static let snapDistance = 0.015
    /// Posun v bodech obrazovky převedený na podíly plátna, omezený na 0…1, s přitažením na 0.5.
    static func moved(x: Double, y: Double, by translation: CGSize, canvas: CGSize) -> (x: Double, y: Double, snapX: Bool, snapY: Bool)
    static func scaled(_ scale: Double, by magnification: Double) -> Double        // 0.3…4
    static func rotated(_ rotation: Double, by delta: Double) -> Double            // normalizace do (-π, π]
    static func isOverTrash(_ point: CGPoint, trashCenter: CGPoint) -> Bool        // vzdálenost ≤ 44
}
// StoryBuilderModel
func transform(_ id: String, _ change: (inout SocialStoryLayer) -> Void)
func remove(_ id: String)
```

**Gesta** (na každé vrstvě v builderu, současně `DragGesture`, `MagnifyGesture`, `RotateGesture`):
- Na začátku gesta: `bringToFront` a `selectedID`.
- Hodnoty se počítají od stavu na začátku gesta, ne přičítáním po kouscích.
- Během tažení:
  - Ukáže se koš (rozhodnutí 7).
  - Svislé a vodorovné vodítko středu (1 bod, `white.opacity(0.6)`) svítí, když je `snapX`/`snapY`.
  - Haptika při vstupu do přitažení a do koše.
- Puštění nad košem → `remove`.
- Během gesta se schovají horní a dolní lišty builderu (při `reduceMotion` bez animace).
- Gesta pozadí (Task 3) platí, jen když se gesto nezačalo na vrstvě.

- [ ] **Krok 1: Napiš padající testy** `StoryLayerTransformTests`:
  - `moveConvertsToFractions`: z `(0.5, 0.5)` o `(54, -96)` na plátně 540×960 → `(0.6, 0.4)`, žádné přitažení.
  - `moveClampsToCanvas`: z `(0.9, 0.1)` o `(500, -500)` → `(1.0, 0.0)`.
  - `snapsToCenter`: z `(0.49, 0.3)` o `(2.7, 0)` na 540×960 (cíl 0.495) → `x == 0.5`, `snapX == true`, `snapY == false`.
  - `scaleClamped`: `scaled(1, by: 10) == 4`, `scaled(1, by: 0.1) == 0.3`, `scaled(2, by: 1.5) == 3`.
  - `rotationNormalized`: `rotated(3, by: 1)` leží v `(-π, π]` a rovná se `4 - 2π`.
  - `trashHit`: bod 40 bodů od středu je v koši, 50 bodů už ne.
- [ ] **Krok 2:** Spusť suitu. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj logiku a gesta.
- [ ] **Krok 4:** Testy (PASS) a celý build.
- [ ] **Krok 5:** Commit `Stories: layer gestures, center snapping and trash`.

### Task 6: Zapojení do řady, kroužek nahrávání a ruční ověření

**Soubory:**
- Upravit: `Dartiqo/Features/Social/Stories/SocialStoryRow.swift`, `Dartiqo/Features/Social/SocialHomeView.swift`.

**Řada:**
- `SocialHomeView` předá `onCreate`, které otevře `fullScreenCover` se `StoryBuilderView(stories:)`.
- Vlastní kroužek podle `stories.upload`:
  - `.sending(p)`: prstenec průběhu `Theme.brand` od 0 do `p` (při `reduceMotion` bez animace) a avatar ztlumený na 0.6.
  - `.failed`: červený prstenec (`Theme.negative`) a ikona vykřičníku. Klepnutí otevře `confirmationDialog` se zprávou chyby a tlačítky „Zkusit znovu“ (`retryUpload`) a „Zahodit“ (`dismissFailedUpload`).
  - `nil`: chování z fáze 2. Story hraje a „+“ otevře builder.
- Po úspěšném nahrání se kroužek hned změní na neviděný stav s mou novou Story. Přes `insertMine` to jde bez nového načtení.

- [ ] **Krok 1:** Implementuj. Pak celý build a všechny Story suity do PASS:
  - fáze 2: `SocialStoryDecodeTests`, `SocialStoriesModelTests`, `StoryCanvasGeometryTests`, `StoryPlaybackTests`;
  - fáze 3: `SocialStoryDraftTests`, `SocialStoriesUploadTests`, `StoryPhotoCropTests`, `StoryBuilderModelTests`, `StoryBuilderTextTests`, `StoryLayerTransformTests`.
- [ ] **Krok 2: Ruční ověření** na simulátoru proti lokálnímu backendu (stejný postup jako Task 6 fáze 2, testovací účty jen v lokální DB, potom uklidit). Ověř:
  1. Klepnutí na vlastní fotku otevře builder.
  2. Textová Story na přechodu se dvěma texty v různých stylech, otočeným a zvětšeným, se sdílí. Kroužek ukáže průběh, pak Story přehraj. Text musí sedět na stejném místě a lámat se stejně jako v builderu (porovnej screenshoty).
  3. Fotka z galerie (simulátor má vzorové fotky), posunutá a přiblížená, se sdílí a v přehrávači má stejný výřez.
  4. Text přetažený do koše zmizí a vodítko středu se ukáže.
  5. Zastavený server při sdílení dá červený kroužek. Po spuštění serveru „Zkusit znovu“ vytvoří jedinou Story (`SELECT COUNT(*)` v `social_stories` pro testovací účet).
  6. Zavření rozdělané Story se zeptá „Zahodit Story?“.

  Screenshoty builderu a výsledné Story ulož do `/private/tmp/claude-501/s/131297037343/scratchpad/stories-phase3/` pro uživatele. Testovací data a server ukliď.
- [ ] **Krok 3:** `graphify update .` a commit `Stories: builder from the row with upload progress`.

---

## Doplněk (2026-12-12): přání uživatele po Task 6

Uživatel v chatu chtěl dvě věci.
- „aby to pozadí bylo vždy od vrchu až dolů, ne uříznuté“. Dnes má plátno 9:16 nahoře a dole černé pruhy (letterbox).
- „pozadí chci vybírat z gradients … takové chci návrhy pozadí, nebo vyberu svoje pozadí z galerie“. Jako vzor uvedl https://backgrounds.supply/tools/spotify-wrapped-template.
  - Ten vzor má tmavý základ a 2–4 velké rozmazané svítivé tvary: tekuté skvrny, kruhy, stuhy, oblouky, záři, pruhy.
  - Má výraznou paletu a filmové zrno.

**Rozhodnutí (moje):**
11. **Plátno vyplní obrazovku (aspect fill), místo aby se do ní vešlo.**
    - `k = max(šířka/1080, výška/1920)` a plátno je vystředěné.
    - Co přečnívá do stran, se ořízne obrazovkou. Na dnešních iPhonech (poměr ~19.5:9) jde o ~9 % plátna z každé strany (vidět je asi 883 z 1080 bodů); výchozí šířka textu 800 se proto do viditelné části vejde i s podkladem.
    - Builder i přehrávač používají stejnou geometrii, takže autor a divák na stejném typu telefonu vidí totéž.
    - Lišty builderu a přehrávače leží přes pozadí. Pod horní a dolní lištou je jemný ztmavovací přechod (scrim) kvůli čitelnosti.
    - Tím se ruší pravidlo specu „letterbox, neořízne se“. Spec se upraví.
12. **Nová pozadí přesně podle vzoru.** Upřesnění uživatele 2026-12-12: „přesně takové gradienty i s tou animací, nebo čistě jen jako pozadí, obojí varianty“.
    - **Co vzor nabízí:** 10 stylů, 17 palet po 5 barvách (okraj → jádro) plus tmavý základ, parametry a pohyb „Flow“.
    - **Jak vzniká vzhled:**
      - Skalární pole podle stylu, zvlněné šumem.
      - Pole se rozdělí do pruhů a ty se barví paletou od základu přes okraj k jádru.
      - Pruhy jsou silně rozmazané a navrch jde zrno.
      - Animace posouvá fázi pole.
    - **Jak to postavím:** vlastní Metal shader (SwiftUI `.colorEffect`), z jejich kódu se nic nepřebírá. Builder i přehrávač kreslí totéž.
    - **Co hráč volí:** styl, paletu a „Animace“ zap/vyp.
13. **Výběr pozadí v builderu.** Panel „Pozadí“ obsahuje:
    - náhledy 10 stylů,
    - 17 palet,
    - přepínač „Animace“,
    - tlačítko galerie jako dnes.
14. **Uložení na serveru:**
    - `gradient` nese klíč `styl.paleta.pohyb`, např. `rings.coral-prism.flow`.
    - Staré klíče zůstávají platné a appka je mapuje na návrh.
    - Backend se upraví v Task 8a.

### Task 7: Pozadí přes celou výšku (aspect fill)

**Soubory:**
- Upravit: `StoryCanvas.swift` (`StoryCanvasGeometry`), `SocialStoryPlayerView.swift`, `StoryBuilderView.swift`, `StoryMediaPrep.swift` (jen komentáře nebo dokumentace, pokud je potřeba).
- Upravit: `docs/superpowers/specs/2026-12-11-social-stories-design.md`, odstavec „Plátno je logicky 1080 × 1920 … (letterbox)“, podle rozhodnutí 11.
- Test: `DartiqoTests/StoryCanvasGeometryTests.swift`.

**Rozhraní:** `StoryCanvasGeometry(container:)` zůstává.
- `frame` je teď nejmenší 9:16 obdélník, který container **pokryje**, vystředěný. Může mít záporné `x` nebo `y`.
- `k = frame.width / 1080`.
- `point(x:y:)` se nemění.
- `visibleRect: CGRect` je část plátna v bodech plátna 1080×1920, kterou je na obrazovce vidět.

**Pohled:**
- Přehrávač i builder kreslí plátno přes celou obrazovku (`ignoresSafeArea`) a ořízne ho containerem.
- Horní a dolní lišty zůstávají v safe area nad plátnem.
- Scrim nahoře a dole je `LinearGradient` z `Color.black.opacity(0.45)` do průhledné, výška 140 bodů. Při `reduceMotion` se nic neanimuje.
- Fotka v builderu (`StoryPhotoFraming`, `drawRect`) se nemění: počítá v bodech plátna a ořez do 1080×1920 zůstává. Jen je teď vidět menší část do stran.

- [ ] **Krok 1: Uprav a doplň testy** `StoryCanvasGeometryTests`:
  - `fillsTallContainer`: container 390×844 dá:
    - `k == 844/1920` (±0.0001), `frame.height == 844`;
    - `frame.width == 1080 * 844/1920` a `frame.minX == (390 - frame.width)/2` (záporné);
    - `visibleRect.minX > 0` a `visibleRect.height == 1920`.
  - `fillsWideContainer`: container 1000×1000 dá `frame.width == 1000` a `frame.height == 1000*1920/1080`, vystředěné svisle.
  - `pointScales` se upraví na novou geometrii. Střed `(0.5, 0.5)` je vždy střed containeru.
  - Staré testy `fitsTallContainer` a `fitsWideContainer` se nahradí.
- [ ] **Krok 2:** Spusť suitu. Očekávání: FAIL.
- [ ] **Krok 3:** Implementuj geometrii, celoobrazovkové plátno v přehrávači i builderu, scrimy a úpravu specu.
- [ ] **Krok 4:** Všechny Story suity (PASS) a celý build.
  - **Ruční kontrola:** přehrávač i builder mají pozadí od horního do dolního okraje obrazovky a žádné černé pruhy.
  - **Screenshot:** `/private/tmp/claude-501/s/131297037343/scratchpad/stories-phase3/fill-*.png`.
- [ ] **Krok 5:** Commit `Stories: background fills the screen top to bottom`.

### Task 8a: Backend: klíče návrhů pozadí

**Repozitář:** backend worktree `/Applications/XAMPP/xamppfiles/htdocs/dartiqo/.claude/worktrees/dartiqo-social` (větev `claude/dartiqo-social`), PHP `/Applications/XAMPP/xamppfiles/bin/php`, DB `dartiqo_social`, testy `tests/social/run.php`.

**Soubory:**
- Vytvořit: `database/social/migrations/0013_story_design_key.sql` (`gradient VARCHAR(48) NULL`).
- Upravit: `app/Social/Stories/StoryLayers.php` (`DESIGN_STYLES`, `DESIGN_PALETTES`, `DESIGN_MOTIONS`, `static function isBackground(string $key): bool`), `app/Social/Stories/StoryService.php:64` (validace přes `isBackground`).
- Test: `tests/social/run.php`.

**Hodnoty:**
- `DESIGN_STYLES = ['liquid','rings','edges','corners','ribbon','arcs','glow','signal','sweep','tide']`.
- `DESIGN_PALETTES = ['coral-prism','neon-contour','lime-ripple','coral-night','lavender-haze','olive-glow','ice-spectrum','rose-heat','iridescent-swirl','signal-arcs','album-crate','party-glow','signal-green','coral-sweep','ember-tide','mint-silk','neon-poster']`.
- `DESIGN_MOTIONS = ['still','flow']`.
- `isBackground`: starý klíč z `GRADIENTS`, nebo přesně `styl.paleta.pohyb` z těchto seznamů.

- [ ] **Krok 1:** Testy v `run.php`: `rings.coral-prism.flow` projde a vrátí se stejně; `dusk` projde; `rings.coral-prism` (bez pohybu), `rings.unknown.flow`, `RINGS.coral-prism.flow` a 49 znaků se odmítnou.
- [ ] **Krok 2:** Spusť `php tests/social/run.php`. Očekávání: nové kontroly FAIL.
- [ ] **Krok 3:** Implementuj, migraci spusť na lokální DB `dartiqo_social`.
- [ ] **Krok 4:** `php tests/social/run.php` celý PASS.
- [ ] **Krok 5:** Commit v backend worktree `Social: story background design keys`.

### Task 8: Pozadí „wrapped“: Metal shader, statické i animované

**Soubory:**
- Vytvořit: `Dartiqo/Features/Social/Stories/Background/StoryBackgroundShader.metal`, `StoryBackgroundDesign.swift` (model + pohled), `StoryBackgroundPicker.swift` (panel v builderu).
- Upravit: `StoryCanvas.swift` (gradientové pozadí `.remote` i `.local` kreslí `StoryBackgroundDesignView`), `StoryBuilderModel.swift` (pozadí `.gradient(String)` nese klíč návrhu; výchozí `liquid.signal-green.flow`), `StoryBuilderView.swift` (panel místo pásu koleček), `Dartiqo/Design/Theme.swift` (`storyPalettes`; `storyGradients` odstranit, až ho nic nepoužívá).
- Test: `DartiqoTests/StoryBackgroundDesignTests.swift`.

**Rozhraní:**
```swift
nonisolated enum StoryBackgroundStyle: String, CaseIterable { case liquid, rings, edges, corners, ribbon, arcs, glow, signal, sweep, tide }
nonisolated enum StoryBackgroundMotion: String { case still, flow }
nonisolated struct StoryBackgroundPalette: Equatable { var id: String; var name: String; var colors: [String]; var base: String }  // 5 hex okraj→jádro + hex základu
nonisolated struct StoryBackgroundDesign: Equatable {
    var style: StoryBackgroundStyle
    var palette: StoryBackgroundPalette
    var motion: StoryBackgroundMotion
    var key: String { get }                       // "styl.paleta.pohyb"
    init?(key: String)                            // nový klíč; nil pro neznámý
    static func resolve(_ key: String) -> StoryBackgroundDesign   // nový klíč, starý klíč (mapa níže), jinak výchozí
    static let `default`: StoryBackgroundDesign   // liquid.signal-green.flow
}
struct StoryBackgroundDesignView: View {
    init(design: StoryBackgroundDesign, k: CGFloat, animated: Bool)   // animated = motion == .flow && !reduceMotion && přehrává se/je vidět
}
```

**Palety** (`Theme.storyPalettes`, pořadí jako ve vzoru; barvy okraj → jádro, pak základ):

| id | název | barvy | základ |
|---|---|---|---|
| coral-prism | Korálový hranol | #6A782E #F8715F #989CFB #CFF6FC #67CFD6 | #262521 |
| neon-contour | Neonové vrstevnice | #643837 #B16254 #14D66B #48A2DC #A4DEF8 | #222121 |
| lime-ripple | Limetkové vlnky | #3E3A6D #4C4A97 #A0A0F4 #7FA83A #CCEC74 | #1F1F1F |
| coral-night | Korálová noc | #3B2A29 #714945 #CC5C4C #F4948C #52A280 | #1F1F1F |
| lavender-haze | Levandulový opar | #232239 #3E3A6D #4C4A97 #7293AB #A0A0F4 | #1F1F1F |
| olive-glow | Olivová záře | #222F1E #42452D #5A5A3A #C7797C #CCEC74 | #1F1F1F |
| ice-spectrum | Ledové spektrum | #B16254 #14D66B #48A2DC #A0A0F4 #CFF6FC | #141414 |
| rose-heat | Růžový žár | #CC5C4C #F8715F #D387B0 #989CFB #CFF6FC | #302020 |
| iridescent-swirl | Duhový vír | #C24A3A #22CF6E #3C8CF0 #86A8F6 #D2D6FF | #1C1214 |
| signal-arcs | Signální oblouky | #3A2F9E #7F8BE6 #638149 #A8C8A8 #CDF1F2 | #161618 |
| album-crate | Bedna desek | #3A35B0 #6F6AF0 #3FBF7A #C9E46A #F2B54A | #1C1A3A |
| party-glow | Párty záře | #3E3A8C #F4948C #78D8F0 #A0A0F4 #DCD8FF | #141320 |
| signal-green | Signální zelená | #4434B0 #5D82E4 #8FD8C6 #5E9C34 #447E24 | #1E1D25 |
| coral-sweep | Korálový oblouk | #5E7A2E #F07264 #9C9CF8 #62D3D3 #E2FBF6 | #1F1F1F |
| ember-tide | Žhavý příliv | #E2501E #F2913A #2F6FE0 #74C9F2 #EEF7FF | #1D1D21 |
| mint-silk | Mátové hedvábí | #26C998 #9CE9D2 #F2CDE9 #9CE9D2 #26C998 | #16C291 |
| neon-poster | Neonový plakát | #8E2C2C #E0503C #22C86A #3C7EEA #7FE3EE | #121012 |

**Styly** (tvar pole v souřadnicích plátna 0–1; české názvy v panelu):
- `liquid` „Tekutina“: barva roztavená přes celé plátno (pomalý šum s velkým měřítkem).
- `rings` „Kruhy“: soustředné vrstevnice kolem bodu (0.5, 0.62).
- `edges` „Okraje“: oblouky od horního a dolního okraje, klidný střed.
- `corners` „Rohy“: víry ve dvou protilehlých rozích (vlevo nahoře, vpravo dole).
- `ribbon` „Stuha“: jeden široký diagonální proud.
- `arcs` „Oblouky“: naskládané oblouky padající shora ze středu.
- `glow` „Záře“: měkké světlo stékající shora.
- `signal` „Signál“: měkké oblouky shora a zdola, tmavý střed.
- `sweep` „Vějíř“: vějíř srpků z levého horního rohu.
- `tide` „Příliv“: zvlněné pruhy stoupající od spodního okraje.

**Shader (rozhodnutí 12):** jedna funkce `[[stitchable]] half4 storyBackground(float2 position, half4 color, float2 size, float time, float style, float k, ...barvy jako float4 ×6...)`.
1. Normalizace pozice na plátno 0–1 (podle `size` = 1080×1920 × k).
2. Skalární pole podle stylu.
3. Zvlnění 2D šumem (value/simplex noise, vlastní implementace), síla 0.3.
4. Při `flow` se fáze pole posouvá `time × 0.5` (cyklus cca 20 s, plynulý, bez skoků).
5. Pole → pruhy (počet podle „pruhy 0.5“ ≈ 5 pruhů v dosahu), mezi pruhy hladký přechod (rozmazání 0.95 = velmi měkké hrany).
6. Barva pruhu: základ → okraj → … → jádro podle hloubky pruhu (rampa 5 barev); mimo dosah základ.
7. Zrno: hash šum podle pixelu (statický), síla 0.35, režim overlay.
Rozměry jsou v bodech plátna, takže na každém displeji stejný vzhled.

**Animace:**
- Přehrávač: při `flow` `TimelineView(.animation(minimumInterval: 1/30))` předává čas; při pauze, `reduceMotion` nebo `still` se čas nemění (statický snímek z `time = 0`).
- Builder: animuje se jen plátno (náhledy v panelu jsou statické).
- Starý klíč → návrh: `dusk`→`liquid.lavender-haze.still`, `ember`→`glow.ember-tide.still`, `ocean`→`sweep.ice-spectrum.still`, `forest`→`rings.signal-green.still`, `violet`→`ribbon.party-glow.still`, `steel`→`edges.lavender-haze.still`, `sunrise`→`arcs.coral-sweep.still`, `night`→`signal.signal-arcs.still`.

**Panel v builderu (rozhodnutí 13):** tlačítko „Pozadí“ ve spodní liště otevře panel (sheet `.medium`): nahoře náhledy 10 stylů (60×106 bodů, statický shader s vybranou paletou), pod nimi 17 palet jako proužky 5 barev s názvem, přepínač „Animace“ (výchozí zapnuto), a „Vybrat z galerie“ (PhotosPicker jako dnes). Výběr se hned ukáže na plátně.

- [ ] **Krok 1: Napiš padající testy** `StoryBackgroundDesignTests`:
  - `keyRoundTrip`: `StoryBackgroundDesign(key: "rings.coral-prism.flow")?.key == "rings.coral-prism.flow"`; `init?(key:)` je nil pro `rings.coral-prism`, `rings.nope.flow`, `x.signal-green.still`.
  - `paletteData`: 17 palet, id přesně ze seznamu Task 8a, každá má 5 platných hex barev a hex základ; `signal-green.colors == ["#4434B0","#5D82E4","#8FD8C6","#5E9C34","#447E24"]`.
  - `legacyKeysResolve`: všech 8 starých klíčů dá návrh podle mapy; neznámý klíč dá `.default`.
  - `stylesMatchServer`: `StoryBackgroundStyle.allCases.map(\.rawValue)` je přesně `DESIGN_STYLES` z Task 8a.
  - `draftCarriesDesignKey`: builder s návrhem `tide.ember-tide.still` dá `makeDraft()` s `.gradient("tide.ember-tide.still")`.
- [ ] **Krok 2:** Spusť suitu. Očekávání: build selže.
- [ ] **Krok 3:** Implementuj shader, pohled, panel, napojení do `StoryCanvas` a builderu. `#Preview` s mřížkou 10 stylů × 3 palety a jedním animovaným.
- [ ] **Krok 4:** Testy (PASS), všechny Story suity a celý build. Ruční kontrola v simulátoru proti lokálnímu backendu (s Task 8a): každý styl s jednou paletou, animace běží v builderu i v přehrávači, „Animace“ vypnuto = statické, Story se uloží s novým klíčem a přehraje se stejně. Porovnej vizuálně se vzorem https://backgrounds.supply/tools/spotify-wrapped-template (stejný styl a paleta vedle sebe). Screenshoty `/private/tmp/claude-501/s/131297037343/scratchpad/stories-phase3/design-*.png`.
- [ ] **Krok 5:** Commit `Stories: wrapped-style backgrounds, still and animated`.

## Doplněk 2 (2026-12-12): hotové návrhy, vlastní barvy, parametry

**Požadavek uživatele:** „tady odsud si stáhni další varianty, ať jich je opravdu hodně… zároveň chci, abych si mohl vybrat z té palety barev nebo rovnou vybrat sám všechny barvy“.

**Co vzor ještě má (prošel jsem znovu):**
- 19 hotových návrhů. Každý je kombinace stylu, palety, základu a 7 parametrů.
- Parametry jsou Pruhy, Výplň, Zvlnění, Rozmazání, Úhel, Zrno a Pohyb. Všechny mají rozsah 0–1, jen Úhel má −1–1.
- Pět barev jde měnit jednotlivě.
- „Obrátit barvy“.
- Čtyři základy plus vlastní: Uhel #1F1F1F, Skoro černá #141414, Olivově černá #262521, Inkoust #232239.
- „Náhodně“ (Shuffle).
- Hodnoty jsou fakta (hex barvy a čísla). Názvy dáváme vlastní české a jejich kód nepřebíráme.

**Rozhodnutí (moje):**
15. **Klíč pozadí v2 nese celý návrh, takže server nepotřebuje seznam palet.**
    - Tvar: `<styl>.<pohyb>.<36 hex>.<21 číslic>`, například `rings.flow.c24a3a22cf6e3c8cf086a8f6d2d6ff1c1214.095100095080035055050`.
      - 36 hex je 5 barev od okraje k jádru a za nimi základ, malými písmeny.
      - 21 číslic je 7 trojic `000`–`100` v pořadí pruhy, výplň, zvlnění, rozmazání, úhel, zrno, pohyb.
      - Úhel se ukládá jako `(úhel+1)×50`.
    - Délka je vždy 7 až 72 znaků, sloupec bude `VARCHAR(96)`.
    - Staré klíče (8 původních a `styl.paleta.pohyb` z Task 8a) zůstávají platné.
    - Appka posílá vždy v2.
16. **Panel „Pozadí“ má tyto sekce:**
    1. **Návrhy:** 19 hotových návrhů a dlaždice „Náhodně“.
    2. **Styl:** 10 stylů.
    3. **Barvy:**
       - 17 palet;
       - pod nimi 5 koleček s aktuálními barvami, každé otevře `ColorPicker` bez průhlednosti, takže barvy jde vybrat úplně vlastní;
       - tlačítko „Obrátit“;
       - řada základů: 4 základy plus vlastní `ColorPicker`.
    4. **Upravit:** 7 posuvníků (Pruhy, Výplň, Zvlnění, Rozmazání, Úhel, Zrno, Rychlost pohybu) a „Animace“ zap/vyp.
    5. **Vybrat z galerie** zůstává jako dnes.
17. **Shader bere parametry jako uniformy.**
    - Mapování parametrů na shader: Pruhy určují počet pruhů, Výplň jak daleko pole sahá, Zvlnění sílu šumu, Rozmazání šířku přechodu mezi pruhy, Úhel otočení pole, Zrno sílu zrna a Pohyb rychlost animace.
    - Výchozí hodnoty bez návrhu: 0.5, 0.5, 0.3, 0.95, 0, 0.35, 0.5.
    - Pruhy mají mezi sebou tmavé mezery základu (vrstevnice), stejně jako ve vzoru.

### Task 9a: Backend: klíč pozadí v2

**Repozitář:** stejný jako v Task 8a.

**Soubory:**
- Vytvořit: `database/social/migrations/0014_story_design_v2.sql` (`gradient VARCHAR(96) NULL`).
- Upravit: `StoryLayers::isBackground`, aby přijal i v2.
- Test: `tests/social/run.php`.

**Pravidlo v2:**
- Regex `^(liquid|rings|edges|corners|ribbon|arcs|glow|signal|sweep|tide)\.(still|flow)\.[0-9a-f]{36}\.[0-9]{21}$`.
- Navíc každá trojice číslic je ≤ 100.

- [ ] **Krok 1:** Napiš testy.
  - Projde a vrátí se beze změny: `rings.flow.c24a3a22cf6e3c8cf086a8f6d2d6ff1c1214.095100095080035055050`.
  - Odmítnou se:
    - trojice `101`;
    - velká písmena v hex;
    - 35 hex znaků;
    - neznámý styl;
    - chybějící část.
  - Staré klíče i klíče z 8a dál projdou.
- [ ] **Krok 2:** Testy musí nejdřív selhat (RED).
- [ ] **Krok 3:** Implementuj a spusť migraci na `dartiqo_social`.
- [ ] **Krok 4:** Celé `run.php` prochází (GREEN).
- [ ] **Krok 5:** Commit `Social: story background design keys v2`.

### Task 9: Hotové návrhy, vlastní barvy a parametry

**Soubory:**
- Upravit:
  - `Background/StoryBackgroundDesign.swift`;
  - `Background/StoryBackgroundShader.metal`;
  - `Background/StoryBackgroundPicker.swift`;
  - `StoryBuilderModel.swift`;
  - `Theme.swift` (`storyPresets`, `storyBases`).
- Test: `DartiqoTests/StoryBackgroundDesignTests.swift`.

**Rozhraní:**
```swift
nonisolated struct StoryBackgroundParams: Equatable { var bands, fill, warp, blur, angle, grain, motion: Double  // angle −1…1, ostatní 0…1
    static let `default`: StoryBackgroundParams }
nonisolated struct StoryBackgroundDesign: Equatable {
    var style: StoryBackgroundStyle
    var colors: [String]        // 5 hex okraj→jádro, "#RRGGBB"
    var base: String            // hex
    var params: StoryBackgroundParams
    var motion: StoryBackgroundMotion
    var key: String { get }                      // v2
    init?(key: String)                           // v2 striktně
    static func resolve(_ key: String) -> StoryBackgroundDesign   // v2, klíč z 8a, starý klíč, jinak výchozí
    func reversed() -> StoryBackgroundDesign     // pořadí 5 barev obrácené
    static func random<G: RandomNumberGenerator>(using: inout G) -> StoryBackgroundDesign   // náhodný styl a paleta z Theme, parametry z rozsahů hotových návrhů
}
```
- `StoryBackgroundPalette` zůstává jako zdroj barev pro výběr.
- Hodnoty se před zakódováním zaokrouhlí na setiny a ořežou do rozsahu.

**Hotové návrhy** (`Theme.storyPresets`, v tomto pořadí). Sloupce: styl, paleta (id z Task 8), základ, parametry v pořadí pruhy, výplň, zvlnění, rozmazání, úhel, zrno, pohyb.

| id | název | styl | paleta | základ | parametry |
|---|---|---|---|---|---|
| signal-waves | Signální vlny | signal | signal-green | #1E1D25 | .5 .5 .3 .95 0 .35 .5 |
| signal-arcs | Signální oblouky | arcs | signal-arcs | #161618 | .5 .5 .35 .75 0 .35 .5 |
| coral-sweep | Korálový vějíř | sweep | coral-sweep | #1F1F1F | .55 .5 .2 .75 0 .3 .5 |
| ember-tide | Žhavý příliv | tide | ember-tide | #1D1D21 | .4 .45 .6 .9 0 .4 .5 |
| neon-swirl | Neonový vír | liquid | neon-poster | #121012 | .9 .25 .8 .85 0 .45 .2 |
| mint-silk | Mátové hedvábí | liquid | mint-silk | #16C291 | 1 .55 .25 .65 0 .15 .2 |
| iridescent-swirl | Duhový vír | rings | iridescent-swirl | #1C1214 | .95 1 .95 .8 −.15 .55 .5 |
| party-glow | Párty záře | glow | party-glow | #141320 | .5 .55 .6 .95 0 .5 .2 |
| album-crate | Bedna desek | liquid | album-crate | #1C1A3A | .55 .75 .6 .95 0 .5 .2 |
| prism-liquid | Hranolová tekutina | liquid | coral-prism | #262521 | .85 .7 .8 .8 0 .5 .2 |
| neon-rings | Neonové kruhy | rings | neon-contour | #222121 | .55 .7 .5 .85 −.12 .5 .5 |
| lime-arcs | Limetkové oblouky | edges | lime-ripple | #1F1F1F | .6 .5 .3 .85 0 .35 .5 |
| olive-corners | Olivové rohy | corners | olive-glow | #1F1F1F | .4 .6 .6 .95 0 .4 .5 |
| spectrum-corners | Spektrální rohy | corners | neon-contour | #222121 | .55 .55 .6 .85 0 .4 .5 |
| coral-arcs | Korálové oblouky | arcs | coral-night | #1F1F1F | .35 .55 .3 .4 0 .35 .5 |
| lavender-corners | Levandulové rohy | corners | lavender-haze | #1F1F1F | .45 .6 .5 .85 0 .4 .5 |
| neon-ribbon | Neonová stuha | ribbon | neon-contour | #222121 | .5 .65 .6 .85 .06 .5 .5 |
| ice-rings | Ledové kruhy | rings | ice-spectrum | #141414 | .7 .85 .4 .7 0 .5 .5 |
| rose-liquid | Růžová tekutina | liquid | rose-heat | #302020 | .55 .5 .7 .85 0 .5 .2 |

**Základy** (`Theme.storyBases`):

| Název | Barva |
|---|---|
| Uhel | #1F1F1F |
| Skoro černá | #141414 |
| Olivově černá | #262521 |
| Inkoust | #232239 |

- [ ] **Krok 1: Testy.**
  - `v2RoundTrip`: klíč z Task 9a se převede na návrh a zpět na stejný klíč.
  - `v2Strict`: `init?(key:)` vrátí nil pro trojici 101, velká písmena, 35 hex znaků a chybějící část.
  - `paramsEncode`: úhel −1 se zakóduje jako `000`, 1 jako `100` a −0.15 jako `042` (zaokrouhleno). Hodnota mimo rozsah se ořízne.
  - `resolvesOldKeys`: klíč z Task 8a i starý klíč dají návrh s výchozími parametry a barvami palety.
  - `presets`:
    - je jich 19;
    - id jsou unikátní;
    - `neon-rings` má styl rings, barvy neon-contour, základ #222121 a úhel −0.12.
  - `reversedSwapsColors`: obrácení prohodí pořadí 5 barev a základ nechá.
  - `randomIsValid`: 50 náhodných návrhů se seedovaným generátorem projde přes `key` a zpět přes `init?(key:)`.
  - `draftCarriesV2Key`: `makeDraft()` pošle klíč v2.
- [ ] **Krok 2:** Testy musí nejdřív selhat (RED).
- [ ] **Krok 3:** Implementuj.
  - Shader dostane parametry jako uniformy podle rozhodnutí 17.
  - Panel má sekce podle rozhodnutí 16.
  - Náhledy návrhů jsou statické.
  - Vlastní barva z `ColorPicker` se převede na sRGB hex.
- [ ] **Krok 4:** Ověř.
  - Všechny Story suity a build prochází.
  - V simulátoru udělej screenshoty: všech 19 návrhů, vlastní barvy, obrácení a posuvníky.
  - Ověř, že se Story uloží s klíčem v2 a přehraje stejně. Proti lokálnímu backendu použij jen vlastní testovací účty.
- [ ] **Krok 5:** Commit `Stories: background presets, custom colors and tuning`.
