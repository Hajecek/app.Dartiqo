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
    }

    @Test func gradientDraft() async throws {
        let model = StoryBuilderModel()
        model.setGradient("ocean")
        let draft = try #require(await model.makeDraft())
        #expect(draft.background == .gradient("ocean"))
        #expect(draft.layers.isEmpty)
        #expect(draft.audience == .everyone)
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
