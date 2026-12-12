import Testing
@testable import Dartiqo

struct SocialStoryHashtagTests {
    @Test func hashtagRules() {
        #expect(SocialStoryHashtag.normalized("#Darts") == "darts")
        #expect(SocialStoryHashtag.normalized("šipky_2026") == "šipky_2026")
        #expect(SocialStoryHashtag.normalized("  Šipky ") == "šipky")
        #expect(SocialStoryHashtag.normalized("a b") == nil)
        #expect(SocialStoryHashtag.normalized("") == nil)
        #expect(SocialStoryHashtag.normalized("#") == nil)
        #expect(SocialStoryHashtag.normalized(String(repeating: "a", count: 40)) != nil)
        #expect(SocialStoryHashtag.normalized(String(repeating: "a", count: 41)) == nil)
        #expect(SocialStoryHashtag.normalized("180!") == nil)
    }

    @Test func codePointRules() {
        #expect(SocialStoryHashtag.normalized("s\u{030C}ipky") == "šipky")
        #expect(SocialStoryHashtag.normalized(String(repeating: "a", count: 41)) == nil)
        #expect(SocialStoryHashtag.normalized(String(repeating: "a\u{0301}", count: 21)) != nil)
        #expect(SocialStoryHashtag.normalized(String(repeating: "x", count: 40) + "y") == nil)
        #expect(SocialStoryHashtag.normalized("##a") == nil)
        #expect(SocialStoryHashtag.normalized("a b") == nil)
        // Malá písmena „İ“ nesou kombinující značku, kterou server odmítá: neplatné.
        #expect(SocialStoryHashtag.normalized("İ") == nil)
        #expect(SocialStoryHashtag.normalized("a\u{0301}") == "á")
    }
}
