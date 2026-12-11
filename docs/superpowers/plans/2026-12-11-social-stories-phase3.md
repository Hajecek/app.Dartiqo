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
   - Velikost 64, šířka zalomení 900 (v bodech plátna).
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
    - Velikost 64, šířka 900, `x 0.5`, `y 0.4`.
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
