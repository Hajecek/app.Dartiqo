import Foundation

// Texty Safety Shield poskládané z hodnot ze serveru (důvody, stavy, data).

nonisolated extension SafetyText {
    /// Lidský důvod moderace.
    static func reason(_ reason: SafetyReason) -> String {
        switch reason {
        case .offensiveLanguage: reasonOffensiveLanguage
        case .harassment: reasonHarassment
        case .hateSpeech: reasonHateSpeech
        case .sexualContent: reasonSexualContent
        case .violence: reasonViolence
        case .selfHarm: reasonSelfHarm
        case .illicit: reasonIllicit
        case .spam: reasonSpam
        case .scam: reasonScam
        case .suspiciousLink: reasonSuspiciousLink
        case .manualCheck: reasonManualCheck
        case .textInImage: reasonTextInImage
        case .inappropriateImage: reasonInappropriateImage
        case .communityGuidelines: reasonCommunityGuidelines
        }
    }

    /// Důvod nahlášení.
    static func report(_ reason: SafetyReportReason) -> String {
        switch reason {
        case .spam: reportSpam
        case .offensiveLanguage: reportOffensiveLanguage
        case .harassment: reportHarassment
        case .hateSpeech: reportHateSpeech
        case .nudity: reportNudity
        case .violence: reportViolence
        case .impersonation: reportImpersonation
        case .scam: reportScam
        case .other: reportOther
        }
    }

    static func chip(_ kind: SafetyChipKind) -> String {
        switch kind {
        case .pending: chipPending
        case .review: chipReview
        case .rejected: chipRejected
        }
    }

    static func appeal(_ status: SafetyAppealStatus) -> String {
        switch status {
        case .pending: appealPending
        case .upheld: appealUpheld
        case .overturned: appealOverturned
        }
    }

    static func restriction(_ kind: SafetyRestrictionKind) -> String {
        switch kind {
        case .publishBan: restrictionPublishBan
        case .accountReview: restrictionAccountReview
        case .suspension: restrictionSuspension
        }
    }

    static func strikeStatus(_ raw: String) -> String {
        switch raw.lowercased() {
        case "active": strikeActive
        case "expired": strikeExpired
        case "overturned", "revoked": strikeOverturned
        default: raw
        }
    }

    static func reportStatus(_ status: SafetyReportStatus) -> String {
        switch status {
        case .inReview: reportStatusInReview
        case .actionTaken: reportStatusActionTaken
        case .noViolation: reportStatusNoViolation
        }
    }

    static func target(_ raw: String?) -> String {
        switch (raw ?? "").lowercased() {
        case "post": targetPost
        case "comment": targetComment
        case "story": targetStory
        case "profile": targetProfile
        case "message": targetMessage
        default: raw ?? ""
        }
    }

    static func reportTitle(_ target: SafetyReportTarget) -> String {
        switch target {
        case .post: reportTitlePost
        case .comment: reportTitleComment
        case .story: reportTitleStory
        case .profile: reportTitleProfile
        case .message: reportTitleMessage
        }
    }

    /// Zpráva u 403 `restricted`.
    static func restrictedMessage(_ kind: SafetyRestrictionKind, until date: Date?) -> String {
        switch kind {
        case .accountReview:
            return restrictedReview
        case .suspension:
            return date.map { restrictedSuspensionUntil(format($0)) } ?? restrictedSuspension
        case .publishBan:
            return date.map { restrictedUntil(format($0)) } ?? restrictedBan
        }
    }

    /// Zpráva u 429 `rate_limited`.
    static func rateLimitedMessage(retryAfter seconds: Int?) -> String {
        guard let seconds, seconds > 0 else { return rateLater }
        if seconds < 90 { return rateSeconds(seconds) }
        return rateMinutes(Int((Double(seconds) / 60).rounded(.up)))
    }

    /// Krátká zpráva pod polem při zamítnutí hned při odeslání (422).
    static func rejectedInline(_ reason: SafetyReason?) -> String {
        guard let reason else { return rejectedInline }
        return rejectedInlineReason(SafetyText.reason(reason))
    }

    /// Datum a čas v jazyce zařízení (např. „14. 12. 2026 18:30“).
    static func format(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }

    /// Jen datum.
    static func day(_ raw: String?) -> String? {
        SafetyDate.parse(raw).map { $0.formatted(date: .abbreviated, time: .omitted) }
    }
}
