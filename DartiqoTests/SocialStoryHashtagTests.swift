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
}
