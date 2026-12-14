import Foundation
import Testing
@testable import Dartiqo

struct SocialLastActiveTests {
    /// Pevná zóna Praha, ať „včera“ nezávisí na simulátoru.
    private static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "cs_CZ")
        c.timeZone = TimeZone(identifier: "Europe/Prague")!
        return c
    }()

    /// 2026-12-14 15:00 v Praze (14:00 UTC).
    private static let now = ISO8601DateFormatter().date(from: "2026-12-14T14:00:00Z")!

    private static func ago(_ seconds: TimeInterval) -> String {
        ISO8601DateFormatter().string(from: now.addingTimeInterval(-seconds))
    }

    private static func text(_ seconds: TimeInterval) -> String? {
        SocialLastActive.text(ago(seconds), now: now, calendar: calendar)
    }

    @Test func nilOrInvalidIsNil() {
        #expect(SocialLastActive.text(nil, now: Self.now, calendar: Self.calendar) == nil)
        #expect(SocialLastActive.text("včera", now: Self.now, calendar: Self.calendar) == nil)
        #expect(SocialLastActive.isNow(nil, now: Self.now) == false)
    }

    @Test func activeNowUnderSixMinutes() {
        #expect(Self.text(0) == "Aktivní teď")
        #expect(Self.text(5 * 60 + 59) == "Aktivní teď")
        #expect(Self.text(-30) == "Aktivní teď")
        #expect(SocialLastActive.isNow(Self.ago(5 * 60 + 59), now: Self.now))
        #expect(!SocialLastActive.isNow(Self.ago(6 * 60), now: Self.now))
    }

    @Test func minutesAndHours() {
        #expect(Self.text(6 * 60) == "Aktivní před 6 min")
        #expect(Self.text(59 * 60 + 59) == "Aktivní před 59 min")
        #expect(Self.text(3600) == "Aktivní před 1 h")
        #expect(Self.text(14 * 3600) == "Aktivní před 14 h")
        // 23:59 zpátky je předchozí kalendářní den, ale pořád v hodinách.
        #expect(Self.text(86_399) == "Aktivní před 23 h")
    }

    @Test func yesterdayByCalendarDay() {
        // 24 h zpátky = 13. 12. 15:00 v Praze.
        #expect(Self.text(86_400) == "Aktivní včera")
        // 13. 12. 0:00:01 v Praze.
        #expect(Self.text(15 * 3600 + 86_400 - 1) == "Aktivní včera")
        // 12. 12. 23:59 v Praze (méně než 48 h, ale dva kalendářní dny).
        #expect(Self.text(15 * 3600 + 86_400 + 60) == "Aktivní před 2 dny")
    }

    @Test func daysUpToSeven() {
        #expect(Self.text(3 * 86_400) == "Aktivní před 3 dny")
        #expect(Self.text(5 * 86_400) == "Aktivní před 5 dny")
        #expect(Self.text(7 * 86_400) == "Aktivní před 7 dny")
    }

    @Test func olderThanSevenDaysIsNil() {
        #expect(Self.text(7 * 86_400 + 1) == nil)
        #expect(Self.text(30 * 86_400) == nil)
    }

    @Test func czechDayPlural() {
        #expect(SocialLastActive.daysWord(1) == "dnem")
        #expect(SocialLastActive.daysWord(2) == "dny")
        #expect(SocialLastActive.daysWord(5) == "dny")
    }

    @Test func conversationDecodesLastActive() throws {
        let author = #"{"publicId":"p1","username":"testik","first":"Test","last":"Ik","photo":null}"#
        let base = #"{"id":"c1","other":\#(author),"state":"active","box":"inbox","outgoingRequest":false,"last":null,"unread":false,"muted":false,"otherLastReadCursor":null,"updatedAt":"2026-12-14T10:00:00Z""#
        let with = try JSONDecoder().decode(SocialConversation.self, from: Data((base + #","lastActiveAt":"2026-12-14T13:58:00Z"}"#).utf8))
        #expect(with.lastActiveAt == "2026-12-14T13:58:00Z")
        let null = try JSONDecoder().decode(SocialConversation.self, from: Data((base + #","lastActiveAt":null}"#).utf8))
        #expect(null.lastActiveAt == nil)
        // Starší server pole neposílá.
        let old = try JSONDecoder().decode(SocialConversation.self, from: Data((base + "}").utf8))
        #expect(old.lastActiveAt == nil)
    }

    @Test func privacySettingsActivityDefaultsOn() throws {
        let old = try JSONDecoder().decode(SocialPrivacySettings.self, from: Data(#"{"audience":"everyone","comments":"everyone","reposts":true,"privateProfile":false}"#.utf8))
        #expect(old.showsActivity)
        let off = try JSONDecoder().decode(SocialPrivacySettings.self, from: Data(#"{"audience":"everyone","comments":"everyone","reposts":true,"activity":false}"#.utf8))
        #expect(!off.showsActivity)
    }
}
