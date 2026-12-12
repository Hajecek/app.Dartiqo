import Foundation
import Testing
@testable import Dartiqo

struct SocialOpponentFormTests {
    private static let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func defaultDraftIsValidAndDefault() {
        var draft = SocialOpponentDraft()
        draft.at = SocialOpponentDraft.defaultAt(now: Self.now)
        #expect(draft.isValid(now: Self.now))
        #expect(draft.isDefault(now: Self.now))
    }

    @Test func staleDefaultTimeStillCountsAsDefault() {
        var draft = SocialOpponentDraft()
        draft.at = Self.now.addingTimeInterval(-3600)
        #expect(draft.isDefault(now: Self.now))
        draft.refreshAt(now: Self.now)
        #expect(draft.isValid(now: Self.now))
    }

    @Test func changeIsNotDefault() {
        var draft = SocialOpponentDraft()
        draft.at = SocialOpponentDraft.defaultAt(now: Self.now)
        draft.setOnline(true)
        #expect(!draft.isDefault(now: Self.now))
        draft.setOnline(false)
        #expect(draft.isDefault(now: Self.now))
    }

    @Test func onlineForcesX01AndOfflineKeepsItValid() {
        var draft = SocialOpponentDraft()
        draft.at = SocialOpponentDraft.defaultAt(now: Self.now)
        draft.mode = .cricket
        draft.setOnline(true)
        #expect(draft.mode == .x01)
        #expect(draft.isValid(now: Self.now))
        draft.setOnline(false)
        #expect(draft.mode == .x01)
        #expect(draft.isValid(now: Self.now))
    }

    @Test func levelIsNormalised() {
        var draft = SocialOpponentDraft()
        draft.setLevel(min: 80, max: 40)
        #expect(draft.levelMin == 40 && draft.levelMax == 80)
        draft.setLevel(min: -10, max: 400)
        #expect(draft.levelMin == 0 && draft.levelMax == 180)
        draft.setLevel(min: 50, max: nil)
        #expect(draft.levelMin == nil && draft.levelMax == nil)
    }

    @Test func lengthStaysInServerRange() {
        var draft = SocialOpponentDraft()
        draft.at = SocialOpponentDraft.defaultAt(now: Self.now)
        for format in MatchFormat.allCases {
            for legs in [1, 3, 15, 40] {
                for sets in [1, 5, 13, 40] {
                    draft.applyLength(format: format, setsShown: sets, legsShown: legs)
                    #expect(draft.isValid(now: Self.now))
                    #expect(draft.format == format)
                }
            }
        }
    }

    @Test func previewIsOpenWithoutApplicants() {
        var draft = SocialOpponentDraft()
        draft.mode = .cricket
        let search = draft.previewSearch()
        #expect(search.status == .open)
        #expect(search.startingScore == nil && search.outRule == nil)
        #expect(search.offers == 0 && search.applicants.isEmpty)
    }
}
