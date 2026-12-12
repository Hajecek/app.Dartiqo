import SwiftUI
import Testing
@testable import Dartiqo

@MainActor
struct StoryBuilderModelTests {
    @Test func startsWithGradient() {
        let model = StoryBuilderModel()
        #expect(model.background == .gradient(StoryBackgroundDesign.default.key))
        #expect(model.hasContent == false)
        #expect(model.canShare == true)
        // Bezpečné výchozí publikum, dokud nepřijde nastavení soukromí.
        #expect(model.audience == .friends)
    }

    /// Výchozí publikum: načtené nastavení se použije, chyba nechá „Přátelé“, volba uživatele vyhrává.
    @Test func defaultAudience() async {
        let loaded = StoryBuilderModel()
        await loaded.loadDefaultAudience { .everyone }
        #expect(loaded.audience == .everyone)

        let onlyMe = StoryBuilderModel()
        await onlyMe.loadDefaultAudience { .me }
        #expect(onlyMe.audience == .friends)

        let failed = StoryBuilderModel()
        await failed.loadDefaultAudience { throw URLError(.notConnectedToInternet) }
        #expect(failed.audience == .friends)

        let touched = StoryBuilderModel()
        await touched.loadDefaultAudience {
            touched.chooseAudience(.friends)
            return .everyone
        }
        #expect(touched.audience == .friends)
    }

    /// Úpravy v panelu fotku nenahradí, jen si zapamatují návrh; výběr návrhu pozadí přepne.
    @Test func panelEditKeepsPhoto() throws {
        let model = StoryBuilderModel()
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        model.setPhoto(UIGraphicsImageRenderer(size: CGSize(width: 20, height: 40), format: format).image { _ in })
        var tuned = model.design
        tuned.params.bands = 0.12
        tuned.colors[0] = "#123456"
        model.tuneDesign(tuned)
        guard case .photo = model.background else {
            Issue.record("Fotka zmizela po úpravě v panelu")
            return
        }
        #expect(model.design == tuned)
        model.setDesign(tuned)
        #expect(model.background == .gradient(tuned.key))
        // S návrhem na plátně se úprava projeví hned.
        var again = tuned
        again.params.bands = 0.5
        model.tuneDesign(again)
        #expect(model.background == .gradient(again.key))
    }

    /// Úprava v panelu nesmaže připravené video.
    @Test func panelEditKeepsVideo() async throws {
        let output = try Self.tempFile()
        let model = StoryBuilderModel(videoPrep: { _ throws(StoryMediaPrep.Failure) in
            .video(output, durationMs: 1000, poster: Data([1]))
        })
        await model.setVideo(URL(filePath: "/nonexistent.mov"))
        var tuned = model.design
        tuned.params.warp = 0.9
        model.tuneDesign(tuned)
        #expect(model.background == .video(output))
        #expect(FileManager.default.fileExists(atPath: output.path()))
        model.discard()
    }

    /// Video z galerie, které dorazí po sdílení, se smaže a nepřipravuje se; pozadí se nezmění.
    @Test func videoAfterShareIsDeleted() async throws {
        let source = try Self.tempFile()
        let model = StoryBuilderModel(videoPrep: { _ throws(StoryMediaPrep.Failure) in
            Issue.record("Po sdílení se video nemá připravovat")
            throw .failed
        })
        model.markShared()
        await model.setVideo(source)
        #expect(model.background == .gradient(StoryBackgroundDesign.default.key))
        #expect(model.preparing == false)
        #expect(!FileManager.default.fileExists(atPath: source.path()))
    }

    /// Sdílení během přípravy videa: hotové video se smaže, protože už patří odeslané Story jiné pozadí.
    @Test func videoFinishingAfterShareIsDeleted() async throws {
        let output = try Self.tempFile()
        let model = StoryBuilderModel(videoPrep: { _ throws(StoryMediaPrep.Failure) in
            try? await Task.sleep(for: .milliseconds(200))
            return .video(output, durationMs: 1000, poster: Data([1]))
        })
        let task = Task { await model.setVideo(URL(filePath: "/nonexistent.mov")) }
        while !model.preparing { await Task.yield() }
        model.markShared()
        await task.value
        #expect(model.background == .gradient(StoryBackgroundDesign.default.key))
        #expect(!FileManager.default.fileExists(atPath: output.path()))
    }

    /// Během přenosu z galerie nejde sdílet.
    @Test func importingBlocksShare() {
        let model = StoryBuilderModel()
        model.importing = true
        #expect(model.canShare == false)
        model.importing = false
        #expect(model.canShare == true)
    }

    /// Velká fotka se při načtení zmenší na nejvýš 3840 px delší strany, malá zůstane.
    @Test func photoIsDownsampled() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let big = UIGraphicsImageRenderer(size: CGSize(width: 6000, height: 4000), format: format).jpegData(withCompressionQuality: 0.5) { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 6000, height: 4000))
        }
        let image = try #require(await StoryMediaPrep.downsampledPhoto(big))
        #expect(max(image.size.width, image.size.height) * image.scale == 3840)
        #expect(abs(image.size.width / image.size.height - 1.5) < 0.01)

        let small = UIGraphicsImageRenderer(size: CGSize(width: 300, height: 500), format: format).jpegData(withCompressionQuality: 0.5) { _ in }
        let kept = try #require(await StoryMediaPrep.downsampledPhoto(small))
        #expect(kept.size.width * kept.scale == 300)
        #expect(kept.size.height * kept.scale == 500)
        #expect(await StoryMediaPrep.downsampledPhoto(Data([1, 2, 3])) == nil)

        let camera = UIGraphicsImageRenderer(size: CGSize(width: 4000, height: 8000), format: format).image { _ in }
        let shrunk = await StoryMediaPrep.downsampled(camera)
        #expect(max(shrunk.size.width * shrunk.scale, shrunk.size.height * shrunk.scale) <= 3840)
    }

    @Test func gradientDraft() async throws {
        let model = StoryBuilderModel()
        model.setGradient("ocean")
        let draft = try #require(await model.makeDraft())
        #expect(draft.background == .gradient("ocean"))
        #expect(draft.layers.isEmpty)
        #expect(draft.audience == .friends)
    }

    @Test func photoDraftIsCanvasSized() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 400), format: format).image { ctx in
            UIColor.blue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 200, height: 400))
        }
        let model = StoryBuilderModel()
        model.setPhoto(image)
        let draft = try #require(await model.makeDraft())
        guard case .photo(let data) = draft.background else {
            Issue.record("Čekala se fotka, přišlo \(draft.background)")
            return
        }
        let size = try #require(SocialAPI.imageSize(data))
        #expect(size.width == 1080)
        #expect(size.height == 1920)
        #expect(model.hasContent == true)
    }

    /// Builder i přehrávač počítají střed vrstvy stejnou funkcí.
    @Test func placementMatchesCanvas() {
        let layer = SocialStoryLayer(id: "a", x: 0.25, y: 0.75, scale: 2, rotation: 0, z: 0, variant: .light, content: .emoji("🎯"))
        let geometry = StoryCanvasGeometry(container: CGSize(width: 540, height: 960))
        #expect(geometry.center(of: layer) == CGPoint(x: 135, y: 720))
    }

    /// Posun i přiblížení v jednom gestu se sčítají, nepřepisují.
    @Test func gestureCombinesPanAndZoom() {
        let framing = StoryPhotoFraming.gestured(
            from: StoryPhotoFraming(),
            translation: CGSize(width: 50, height: -20),
            magnification: 2,
            k: 0.5,
            imageSize: CGSize(width: 1080, height: 1920)
        )
        #expect(framing.zoom == 2)
        #expect(framing.offset == CGSize(width: 100, height: -40))
    }

    @Test func gestureIsClamped() {
        let framing = StoryPhotoFraming.gestured(
            from: StoryPhotoFraming(zoom: 3),
            translation: CGSize(width: 5000, height: 0),
            magnification: 2,
            k: 1,
            imageSize: CGSize(width: 1080, height: 1920)
        )
        #expect(framing.zoom == 4)
        #expect(framing.offset.width == 1620)
    }

    /// Video, které dorazí po změně pozadí, se zahodí i se souborem a nehlásí chybu.
    @Test func staleVideoResultIsDropped() async throws {
        let output = try Self.tempFile()
        let model = StoryBuilderModel(videoPrep: { _ throws(StoryMediaPrep.Failure) in
            try? await Task.sleep(for: .milliseconds(200))
            return .video(output, durationMs: 1000, poster: Data([1]))
        })
        let task = Task { await model.setVideo(URL(filePath: "/nonexistent.mov")) }
        while !model.preparing { await Task.yield() }
        model.setGradient("ocean")
        await task.value
        #expect(model.background == .gradient("ocean"))
        #expect(model.preparing == false)
        #expect(model.problem == nil)
        #expect(!FileManager.default.fileExists(atPath: output.path()))
    }

    @Test func videoDraftAndDiscardDeletesFile() async throws {
        let output = try Self.tempFile()
        let model = StoryBuilderModel(videoPrep: { _ throws(StoryMediaPrep.Failure) in
            .video(output, durationMs: 1500, poster: Data([1]))
        })
        await model.setVideo(URL(filePath: "/nonexistent.mov"))
        #expect(model.background == .video(output))
        let draft = try #require(await model.makeDraft())
        #expect(draft.background == .video(output, durationMs: 1500, poster: Data([1])))
        model.discard()
        #expect(!FileManager.default.fileExists(atPath: output.path()))
        #expect(await model.makeDraft() == nil)
    }

    @Test func videoProblemTexts() async {
        let tooBig = StoryBuilderModel(videoPrep: { _ throws(StoryMediaPrep.Failure) in throw .tooBig })
        await tooBig.setVideo(URL(filePath: "/nonexistent.mov"))
        #expect(tooBig.problem == "Video je moc velké (max. 30 MB).")
        #expect(tooBig.background == .gradient(StoryBackgroundDesign.default.key))
        tooBig.setGradient("ember")
        #expect(tooBig.problem == nil)
    }

    /// Zavření během přípravy konceptu: nic se neodešle.
    @Test func discardDuringMakeDraftGivesNil() async {
        let model = StoryBuilderModel()
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        model.setPhoto(UIGraphicsImageRenderer(size: CGSize(width: 2000, height: 3000), format: format).image { _ in })
        let task = Task { await model.makeDraft() }
        await Task.yield()
        model.discard()
        #expect(await task.value == nil)
    }

    private static func tempFile() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "story-test-\(UUID().uuidString).mp4")
        try Data([0]).write(to: url)
        return url
    }
}
