import Foundation
import Testing
@testable import Dartiqo

/// Dartiqo Safety Shield: dekódování moderace a chyb, mapování důvodů na texty a sledování kontroly.
@MainActor struct SafetyShieldTests {
    private static let author = #"{"publicId":"p1","username":"testik","first":"Test","last":"Ik","photo":null}"#

    private static func post(extra: String = "") -> Data {
        Data("""
        {"id":"a","cursor":10,"kind":"text","body":"Ahoj","createdAt":"2026-12-11T10:00:00Z","author":\(author),
        "mine":true,"hidden":false,"likes":0,"comments":0,"liked":false\(extra)}
        """.utf8)
    }

    // MARK: Dekódování moderace

    @Test func postModerationDecodes() throws {
        let post = try JSONDecoder().decode(SocialPost.self, from: Self.post(extra: #","moderation":{"state":"REJECTED","jobId":"9b1f","reason":"hate_speech","canAppeal":true,"canEdit":true,"appeal":null,"support":false},"editable":["body"]"#))
        let moderation = try #require(post.moderation)
        #expect(moderation.state == .rejected)
        #expect(moderation.jobId == "9b1f")
        #expect(moderation.reason == .hateSpeech)
        #expect(moderation.canAppeal)
        #expect(moderation.canEdit)
        #expect(moderation.appeal == nil)
        #expect(!moderation.support)
        #expect(moderation.chip == .rejected)
        #expect(post.editable == ["body"])
    }

    @Test func postWithoutModerationIsApproved() throws {
        let plain = try JSONDecoder().decode(SocialPost.self, from: Self.post())
        #expect(plain.moderation == nil)
        let null = try JSONDecoder().decode(SocialPost.self, from: Self.post(extra: #","moderation":null"#))
        #expect(null.moderation == nil)
    }

    @Test func moderationIsLenient() throws {
        // Neznámý stav = pořád neveřejné (v kontrole), neznámý důvod = obecné porušení, chybějící příznaky = false.
        let json = #"{"state":"SOMETHING_NEW","reason":"brand_new_reason","appeal":"weird"}"#
        let moderation = try JSONDecoder().decode(SafetyModeration.self, from: Data(json.utf8))
        #expect(moderation.state == .underReview)
        #expect(moderation.reason == .communityGuidelines)
        #expect(moderation.appeal == .pending)
        #expect(!moderation.canAppeal && !moderation.canEdit && !moderation.support)
        #expect(moderation.isHidden)
    }

    @Test func chipPerState() {
        #expect(SafetyModeration(state: .pending).chip == .pending)
        #expect(SafetyModeration(state: .underReview).chip == .review)
        #expect(SafetyModeration(state: .appealed).chip == .review)
        #expect(SafetyModeration(state: .rejected).chip == .rejected)
        #expect(SafetyModeration(state: .removed).chip == .rejected)
        #expect(SafetyModeration(state: .approved).chip == nil)
        #expect(!SafetyState.pending.isFinal)
        #expect(SafetyState.allFinal.allSatisfy { $0.isFinal })
    }

    @Test func commentAndStoryModerationDecode() throws {
        let comment = """
        {"id":"c1","body":"Ahoj","createdAt":"2026-12-11T10:00:00Z","author":\(Self.author),"mine":true,"canDelete":true,"hidden":false,
        "moderation":{"state":"PENDING","jobId":"j1","reason":null,"canAppeal":false,"canEdit":false,"appeal":null,"support":false}}
        """
        let decoded = try JSONDecoder().decode(SocialComment.self, from: Data(comment.utf8))
        #expect(decoded.moderation?.state == .pending)
        #expect(decoded.moderation?.reason == nil)

        let story = """
        {"id":"s1","author":\(Self.author),"mine":true,"createdAt":"2026-12-11T10:00:00Z","expiresAt":"2026-12-12T10:00:00Z",
        "audience":"everyone","background":{"kind":"gradient","gradient":"dusk","hasPoster":false,"mediaUrl":null,"posterUrl":null},
        "layers":[],"seen":true,"moderation":{"state":"UNDER_REVIEW","jobId":"j2","support":true}}
        """
        let decodedStory = try JSONDecoder().decode(SocialStory.self, from: Data(story.utf8))
        #expect(decodedStory.moderation?.state == .underReview)
        #expect(decodedStory.moderation?.support == true)
    }

    @Test func bioAndProfileModerationDecode() throws {
        let bio = #"{"ok":true,"bio":"Šipky","moderation":{"state":"PENDING","jobId":"b1"}}"#
        let result = try JSONDecoder().decode(SocialAPI.BioResult.self, from: Data(bio.utf8))
        #expect(result.bio == "Šipky")
        #expect(result.moderation?.state == .pending)

        let me = """
        {"ok":true,"user":{"id":1,"username":"testik","email":"t@example.com","first":"Test","last":"Ik"},
        "moderation":{"name":{"state":"PENDING","jobId":"n1"},"photo":null}}
        """
        let response = try JSONDecoder().decode(DartiqoAPI.Response.self, from: Data(me.utf8))
        #expect(response.user?.username == "testik")
        #expect(response.moderation?.name?.state == .pending)
        #expect(response.moderation?.photo == nil)

        // Jiný tvar moderace nesmí shodit odpověď.
        let odd = #"{"ok":true,"user":{"id":1,"username":"t","email":"e","first":"","last":""},"moderation":"nope"}"#
        let tolerant = try JSONDecoder().decode(DartiqoAPI.Response.self, from: Data(odd.utf8))
        #expect(tolerant.user != nil)
        #expect(tolerant.moderation == nil)
    }

    // MARK: Chyby publikování

    @Test func restrictedError() throws {
        let body = #"{"error":"restricted","message":"x","restriction":{"type":"publish_ban","endsAt":"2026-12-20T18:30:00Z"}}"#
        let failure = try #require(SafetyFailure.parse(status: 403, data: Data(body.utf8)))
        guard case .restricted(let kind, let endsAt) = failure else { Issue.record("čekal jsem restricted"); return }
        #expect(kind == .publishBan)
        #expect(endsAt == ISO8601DateFormatter().date(from: "2026-12-20T18:30:00Z"))
        #expect(failure.message == SafetyText.restrictedUntil(SafetyText.format(try #require(endsAt))))

        let review = #"{"error":"restricted","restriction":{"type":"account_review","endsAt":null}}"#
        #expect(SafetyFailure.parse(status: 403, data: Data(review.utf8)) == .restricted(kind: .accountReview, endsAt: nil))
        let suspension = #"{"error":"restricted","restriction":{"type":"suspension"}}"#
        #expect(SafetyFailure.parse(status: 403, data: Data(suspension.utf8))?.message == SafetyText.restrictedSuspension)
    }

    @Test func rateLimitedError() {
        let body = #"{"error":"rate_limited","message":"x","retryAfter":42}"#
        #expect(SafetyFailure.parse(status: 429, data: Data(body.utf8)) == .rateLimited(retryAfter: 42))
        // Bez `retryAfter` v těle se vezme hlavička Retry-After.
        let header = #"{"error":"rate_limited"}"#
        #expect(SafetyFailure.parse(status: 429, data: Data(header.utf8), retryAfterHeader: "120") == .rateLimited(retryAfter: 120))
        #expect(SafetyText.rateLimitedMessage(retryAfter: 42) == SafetyText.rateSeconds(42))
        #expect(SafetyText.rateLimitedMessage(retryAfter: 120) == SafetyText.rateMinutes(2))
        #expect(SafetyText.rateLimitedMessage(retryAfter: nil) == SafetyText.rateLater)
    }

    @Test func moderationErrorAndOthers() {
        let body = #"{"error":"moderation","message":"x","moderation":{"state":"REJECTED","jobId":"j","reason":"spam","canAppeal":true,"canEdit":true}}"#
        guard case .moderation(let moderation) = SafetyFailure.parse(status: 422, data: Data(body.utf8)) else {
            Issue.record("čekal jsem moderation")
            return
        }
        #expect(moderation?.reason == .spam)
        #expect(SafetyFailure.moderation(moderation).message == SafetyText.rejectedInlineReason(SafetyText.reasonSpam))
        // Obyčejná chyba ani nečitelné tělo nejsou Safety Shield.
        #expect(SafetyFailure.parse(status: 422, data: Data(#"{"message":"Text je moc dlouhý."}"#.utf8)) == nil)
        #expect(SafetyFailure.parse(status: 500, data: Data("<html>".utf8)) == nil)
    }

    @Test func httpErrorUsesSafetyMessageAndIsNotRetried() {
        let limited = SocialHTTPError(status: 429, message: "server", safety: .rateLimited(retryAfter: 10))
        #expect(limited.errorDescription == SafetyText.rateSeconds(10))
        #expect(!limited.isTransient)
        #expect(!StoryUploadRetry.isTransient(limited))
        let plain = SocialHTTPError(status: 429, message: "server")
        #expect(plain.errorDescription == "server")
        #expect(plain.isTransient)
    }

    // MARK: Stav účtu, zásady, nahlášení

    @Test func standingDecodes() throws {
        let json = """
        {"ok":true,"activeStrikes":2,
        "restrictions":[{"id":7,"type":"publish_ban","reason":"harassment","startsAt":"2026-12-01T10:00:00Z","endsAt":"2999-01-01T00:00:00Z","appeal":null,"canAppeal":true},
                        {"id":"old","type":"suspension","endsAt":"2001-01-01T00:00:00Z","canAppeal":false}],
        "strikes":[{"category":"harassment","status":"active","createdAt":"2026-12-01T10:00:00Z","expiresAt":"2027-03-01T10:00:00Z"}],
        "appeals":[{"appealId":"a1","status":"pending","createdAt":"2026-12-02T10:00:00Z"}]}
        """
        let standing = try JSONDecoder().decode(SafetyStanding.self, from: Data(json.utf8))
        #expect(standing.activeStrikes == 2)
        #expect(standing.restrictions.first?.id == "7")
        #expect(standing.activeRestrictions().map(\.id) == ["7"])
        #expect(standing.restrictions.first?.canAppeal == true)
        #expect(standing.strikes.first?.reason == .harassment)
        #expect(standing.appeals.first?.status == .pending)
    }

    @Test func guidelinesDecode() throws {
        let json = """
        {"ok":true,"contactEmail":"safety@example.com","urls":{"guidelines":"https://example.com/zasady","terms":"javascript:alert(1)","privacy":null},
        "automatedModeration":{"enabled":true,"externalProvider":""},"reportReasons":["spam"]}
        """
        let guidelines = try JSONDecoder().decode(SafetyGuidelines.self, from: Data(json.utf8))
        #expect(guidelines.contactEmail == "safety@example.com")
        #expect(guidelines.guidelinesURL?.absoluteString == "https://example.com/zasady")
        #expect(guidelines.termsURL == nil)
        #expect(guidelines.privacyURL == nil)
        #expect(guidelines.automatedModeration?.enabled == true)
        // Prázdný poskytovatel se neukáže.
        #expect(guidelines.automatedModeration?.externalProvider == nil)
    }

    @Test func reportsDecode() throws {
        let json = #"{"ok":true,"reports":[{"reportId":"r1","targetType":"story","reason":"spam","status":"action_taken","createdAt":"2026-12-01T10:00:00Z"},{"id":5,"status":"mystery"}]}"#
        struct Page: Decodable { var reports: [SafetyReport] }
        let reports = try JSONDecoder().decode(Page.self, from: Data(json.utf8)).reports
        #expect(reports.map(\.id) == ["r1", "5"])
        #expect(reports[0].status == .actionTaken)
        #expect(reports[0].reportReason == .spam)
        #expect(reports[1].status == .inReview)
    }

    @Test func reportReasonsAndBody() {
        #expect(SocialReportReason.allCases.map(\.rawValue) == [
            "spam", "offensive_language", "harassment", "hate_speech", "nudity", "violence", "impersonation", "scam", "other",
        ])
        let body = SocialAPI.reportBody("profile", "pub1", .impersonation, "")
        #expect(body["targetType"] as? String == "profile")
        #expect(body["targetId"] as? String == "pub1")
        #expect(body["reason"] as? String == "impersonation")
        #expect(body["note"] == nil)
        #expect(SocialAPI.reportBody("story", "s1", .other, "pozor")["note"] as? String == "pozor")
    }

    // MARK: Texty

    /// Každý důvod (moderace i nahlášení) má klíč podle hodnoty ze serveru a překlad v češtině i angličtině.
    @Test func reasonMappingIsLocalized() throws {
        let cs = try #require(Self.bundle("cs"))
        let en = try #require(Self.bundle("en"))
        for reason in SafetyReason.allCases {
            let key = "safety.reason.\(reason.rawValue)"
            #expect(SafetyText.reason(reason) == Bundle.main.localizedString(forKey: key, value: "?", table: "Safety"))
            #expect(Self.translated(key, cs) && Self.translated(key, en), "chybí překlad \(key)")
        }
        for reason in SafetyReportReason.allCases {
            let key = "safety.report.reason.\(reason.rawValue)"
            #expect(SafetyText.report(reason) == Bundle.main.localizedString(forKey: key, value: "?", table: "Safety"))
            #expect(Self.translated(key, cs) && Self.translated(key, en), "chybí překlad \(key)")
        }
        #expect(cs.localizedString(forKey: "safety.rejected.title", value: nil, table: "Safety") == "Obsah nebyl schválen")
        #expect(en.localizedString(forKey: "safety.rejected.title", value: nil, table: "Safety") == "Content not approved")
        #expect(en.localizedString(forKey: "safety.check.body", value: nil, table: "Safety") == "Checking your content against Dartiqo Community Guidelines.")
    }

    @Test func dateParsing() {
        #expect(SafetyDate.parse("2026-12-20T18:30:00Z") != nil)
        #expect(SafetyDate.parse("2026-12-20T18:30:00.250Z") != nil)
        #expect(SafetyDate.parse("2026-12-20 18:30:00") == SafetyDate.parse("2026-12-20T18:30:00Z"))
        #expect(SafetyDate.parse("") == nil)
        #expect(SafetyDate.parse("zítra") == nil)
    }

    // MARK: Sledování kontroly

    @Test func pollDelaysBackOff() {
        #expect(SafetyCenter.pollDelay(after: 0) == 1.5)
        #expect(SafetyCenter.pollDelay(after: 1) > 1.5)
        #expect(SafetyCenter.pollDelay(after: 10) == 3)
    }

    @Test func finalStateShowsSheetAndOverridesFeed() {
        let center = SafetyCenter()
        let ref = SafetyContentRef(.post, "p1")
        let rejected = SafetyModeration(state: .rejected, jobId: "j", reason: .spam, canAppeal: true)
        center.track(ref, rejected)
        #expect(center.sheet == .decision(ref: ref, moderation: rejected))
        #expect(center.checks.isEmpty)
        // Feed má ještě starý stav PENDING, sledování má přednost.
        #expect(center.moderation(for: ref, fallback: SafetyModeration(state: .pending)) == rejected)
    }

    @Test func pendingIsPolledUntilApproved() async throws {
        let center = SafetyCenter()
        var asked = 0
        center.fetchStatus = { _ in
            asked += 1
            return nil
        }
        let ref = SafetyContentRef(.comment, "c1")
        var resolved: SafetyModeration?? = .none
        center.track(ref, SafetyModeration(state: .pending, jobId: "j")) { resolved = .some($0) }
        #expect(center.checks.map(\.ref) == [ref])
        #expect(center.moderation(for: ref, fallback: nil)?.state == .pending)
        for _ in 0..<40 where center.checks.isEmpty == false {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(asked == 1)
        #expect(center.checks.isEmpty)
        #expect(center.sheet == nil)
        #expect(center.moderation(for: ref, fallback: SafetyModeration(state: .pending)) == nil)
        #expect(resolved == .some(nil))
    }

    @Test func safetyErrorsAreHandled() {
        let center = SafetyCenter()
        #expect(center.handle(SocialHTTPError(status: 403, message: "x", safety: .restricted(kind: .publishBan, endsAt: nil))))
        #expect(center.sheet == .failure(.restricted(kind: .publishBan, endsAt: nil)))
        center.sheet = nil
        #expect(center.handle(SafetyProfileRejection(moderation: SafetyProfileModeration(name: SafetyModeration(state: .rejected, reason: .offensiveLanguage)))))
        #expect(center.sheet == .decision(ref: .profileName, moderation: SafetyModeration(state: .rejected, reason: .offensiveLanguage)))
        center.sheet = nil
        #expect(!center.handle(SocialHTTPError(status: 500, message: "x")))
        #expect(!center.handle(APIError.network("offline")))
        #expect(center.sheet == nil)
    }

    private static func bundle(_ language: String) -> Bundle? {
        Bundle.main.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:))
    }

    private static func translated(_ key: String, _ bundle: Bundle) -> Bool {
        let value = bundle.localizedString(forKey: key, value: "\u{0}missing", table: "Safety")
        return value != "\u{0}missing" && value != key && !value.isEmpty
    }
}

private extension SafetyState {
    static let allFinal: [SafetyState] = [.approved, .rejected, .underReview, .appealed, .removed]
}
