import Foundation

// Překlady (cs, en) jsou v Resources/Safety.xcstrings; výchozí text tady je česky.

/// Texty Dartiqo Safety Shield (tabulka `Safety`, čeština je výchozí jazyk, angličtina překlad).
nonisolated enum SafetyText {
    static var checkTitle: String { String(localized: "safety.check.title", defaultValue: "Probíhá bezpečnostní kontrola", table: "Safety") }
    static var checkBody: String { String(localized: "safety.check.body", defaultValue: "Kontrolujeme tvůj obsah podle Zásad komunity Dartiqo.", table: "Safety") }
    static var checkStillTitle: String { String(localized: "safety.check.still.title", defaultValue: "Kontrola ještě běží", table: "Safety") }
    static var checkStillBody: String { String(localized: "safety.check.still.body", defaultValue: "Trvá to déle než obvykle. Výsledek uvidíš u obsahu, jakmile bude hotovo.", table: "Safety") }
    static var published: String { String(localized: "safety.check.published", defaultValue: "Zveřejněno", table: "Safety") }
    static var hideBanner: String { String(localized: "safety.check.hide", defaultValue: "Skrýt", table: "Safety") }
    static var rejectedTitle: String { String(localized: "safety.rejected.title", defaultValue: "Obsah nebyl schválen", table: "Safety") }
    static var removedTitle: String { String(localized: "safety.removed.title", defaultValue: "Obsah byl odstraněn", table: "Safety") }
    static var rejectedBody: String { String(localized: "safety.rejected.body", defaultValue: "Tvůj obsah nesplňuje Zásady komunity Dartiqo.", table: "Safety") }
    static var notPublic: String { String(localized: "safety.notPublic", defaultValue: "Není veřejné, vidíš to jen ty.", table: "Safety") }
    static var supportTitle: String { String(localized: "safety.support.title", defaultValue: "Jsme tu pro tebe", table: "Safety") }
    static var supportBody: String { String(localized: "safety.support.body", defaultValue: "Tenhle obsah jsme nezveřejnili. Jestli ti teď není dobře, nemusíš na to být sám. Promluv si s někým, komu věříš, nebo se obrať na odbornou pomoc.", table: "Safety") }
    static var supportResources: String { String(localized: "safety.support.resources", defaultValue: "Linka první psychické pomoci 116 123 a Linka bezpečí 116 111 jsou zdarma a nonstop. V ohrožení života volej 112.", table: "Safety") }
    static var actionEdit: String { String(localized: "safety.action.edit", defaultValue: "Upravit obsah", table: "Safety") }
    static var actionAppeal: String { String(localized: "safety.action.appeal", defaultValue: "Požádat o přezkum", table: "Safety") }
    static var actionGuidelines: String { String(localized: "safety.action.guidelines", defaultValue: "Zobrazit Zásady komunity", table: "Safety") }
    static var actionDismiss: String { String(localized: "safety.action.dismiss", defaultValue: "Zavřít", table: "Safety") }
    static var actionStanding: String { String(localized: "safety.action.standing", defaultValue: "Stav účtu", table: "Safety") }
    static func rejectedTitle(_ type: SafetyContentType?) -> String {
        switch type {
        case .post: String(localized: "safety.rejected.title.post", defaultValue: "Příspěvek nebyl zveřejněn", table: "Safety")
        case .comment: String(localized: "safety.rejected.title.comment", defaultValue: "Komentář nebyl zveřejněn", table: "Safety")
        case .story: String(localized: "safety.rejected.title.story", defaultValue: "Story nebyla zveřejněna", table: "Safety")
        case .bio: String(localized: "safety.rejected.title.bio", defaultValue: "Bio nebylo uloženo", table: "Safety")
        case .profileName: String(localized: "safety.rejected.title.name", defaultValue: "Jméno nebylo změněno", table: "Safety")
        case .avatar: String(localized: "safety.rejected.title.avatar", defaultValue: "Fotka nebyla změněna", table: "Safety")
        case nil: rejectedTitle
        }
    }
    static var factReason: String { String(localized: "safety.fact.reason", defaultValue: "Důvod", table: "Safety") }
    static var factVisibility: String { String(localized: "safety.fact.visibility", defaultValue: "Kdo to vidí", table: "Safety") }
    static var factReview: String { String(localized: "safety.fact.review", defaultValue: "Nesouhlasíš?", table: "Safety") }
    static var factReviewValue: String { String(localized: "safety.fact.reviewValue", defaultValue: "Rozhodnutí může posoudit člověk z týmu", table: "Safety") }
    static func visibility(_ type: SafetyContentType?) -> String {
        if type?.isProfile == true {
            return String(localized: "safety.visibility.profile", defaultValue: "Ostatní dál vidí to původní", table: "Safety")
        }
        return String(localized: "safety.visibility.own", defaultValue: "Jen ty", table: "Safety")
    }
    /// Nadpis listu po zamítnutí podle typu obsahu.
    static func verdictTitle(_ type: SafetyContentType?, removed: Bool) -> String {
        if removed { return String(localized: "safety.verdict.removed", defaultValue: "Obsah byl odstraněn", table: "Safety") }
        switch type {
        case .comment: return String(localized: "safety.verdict.comment", defaultValue: "Komentář neprošel kontrolou", table: "Safety")
        case .post: return String(localized: "safety.verdict.post", defaultValue: "Příspěvek neprošel kontrolou", table: "Safety")
        case .story: return String(localized: "safety.verdict.story", defaultValue: "Story neprošla kontrolou", table: "Safety")
        case .bio: return String(localized: "safety.verdict.bio", defaultValue: "Bio neprošlo kontrolou", table: "Safety")
        case .profileName: return String(localized: "safety.verdict.name", defaultValue: "Jméno neprošlo kontrolou", table: "Safety")
        case .avatar: return String(localized: "safety.verdict.avatar", defaultValue: "Fotka neprošla kontrolou", table: "Safety")
        case nil: return String(localized: "safety.verdict.generic", defaultValue: "Obsah neprošel kontrolou", table: "Safety")
        }
    }
    static func verdictBody(_ type: SafetyContentType?, canEdit: Bool, canAppeal: Bool) -> String {
        let seen = type?.isProfile == true
            ? String(localized: "safety.verdict.seenProfile", defaultValue: "Ostatní dál vidí to původní.", table: "Safety")
            : String(localized: "safety.verdict.seenOwn", defaultValue: "Ostatní ho neuvidí, zatím je jen tvůj.", table: "Safety")
        let next: String
        switch (canEdit, canAppeal) {
        case (true, true): next = String(localized: "safety.verdict.nextBoth", defaultValue: "Uprav ho, nebo požádej člověka z týmu o schválení.", table: "Safety")
        case (true, false): next = String(localized: "safety.verdict.nextEdit", defaultValue: "Uprav ho a pošli znovu ke kontrole.", table: "Safety")
        case (false, true): next = String(localized: "safety.verdict.nextAppeal", defaultValue: "Myslíš, že je v pořádku? Požádej člověka z týmu o schválení.", table: "Safety")
        case (false, false): next = ""
        }
        return next.isEmpty ? seen : seen + " " + next
    }
    static func verdictEdit(_ type: SafetyContentType?) -> String {
        switch type {
        case .comment: String(localized: "safety.verdict.editComment", defaultValue: "Upravit komentář", table: "Safety")
        case .post: String(localized: "safety.verdict.editPost", defaultValue: "Upravit příspěvek", table: "Safety")
        default: actionEdit
        }
    }
    static var actionAskApproval: String { String(localized: "safety.action.askApproval", defaultValue: "Požádat o schválení", table: "Safety") }
    static var understood: String { String(localized: "safety.understood", defaultValue: "Rozumím", table: "Safety") }
    static var ok: String { String(localized: "safety.ok", defaultValue: "OK", table: "Safety") }
    static var cancel: String { String(localized: "safety.cancel", defaultValue: "Zrušit", table: "Safety") }
    static var reviewTitle: String { String(localized: "safety.review.title", defaultValue: "Obsah se posuzuje", table: "Safety") }
    static var reviewBody: String { String(localized: "safety.review.body", defaultValue: "Tvůj obsah teď posuzuje náš moderátorský tým.", table: "Safety") }
    static var reviewHint: String { String(localized: "safety.review.hint", defaultValue: "Do rozhodnutí ho vidíš jen ty. Výsledek se ukáže u obsahu.", table: "Safety") }
    static var appealTitle: String { String(localized: "safety.appeal.title", defaultValue: "Žádost o přezkum", table: "Safety") }
    static var appealPrompt: String { String(localized: "safety.appeal.prompt", defaultValue: "Napiš, proč si myslíš, že rozhodnutí není správné. Žádost posoudí člověk z našeho týmu.", table: "Safety") }
    static var appealPlaceholder: String { String(localized: "safety.appeal.placeholder", defaultValue: "Tvoje vysvětlení", table: "Safety") }
    static var appealTooShort: String { String(localized: "safety.appeal.tooShort", defaultValue: "Napiš aspoň 5 znaků.", table: "Safety") }
    static var appealSend: String { String(localized: "safety.appeal.send", defaultValue: "Odeslat žádost", table: "Safety") }
    static var appealSentTitle: String { String(localized: "safety.appeal.sent.title", defaultValue: "Žádost odeslána", table: "Safety") }
    static var appealSentBody: String { String(localized: "safety.appeal.sent.body", defaultValue: "Posoudí ji člověk z týmu. Jakmile rozhodne, výsledek se ti hned ukáže tady v appce.", table: "Safety") }
    static var reviewLiveTitle: String { String(localized: "safety.review.live.title", defaultValue: "Posuzuje tým", table: "Safety") }
    static var reviewLiveBody: String { String(localized: "safety.review.live.body", defaultValue: "Výsledek se ukáže hned, jak rozhodne.", table: "Safety") }
    static var reviewApprovedTitle: String { String(localized: "safety.review.approved.title", defaultValue: "Schváleno", table: "Safety") }
    static var reviewUpheldTitle: String { String(localized: "safety.review.upheld.title", defaultValue: "Neschváleno ani po přezkumu", table: "Safety") }
    static var appealPending: String { String(localized: "safety.appeal.status.pending", defaultValue: "Přezkum čeká", table: "Safety") }
    static var appealUpheld: String { String(localized: "safety.appeal.status.upheld", defaultValue: "Rozhodnutí potvrzeno", table: "Safety") }
    static var appealOverturned: String { String(localized: "safety.appeal.status.overturned", defaultValue: "Rozhodnutí zrušeno", table: "Safety") }
    static var chipPending: String { String(localized: "safety.chip.pending", defaultValue: "Kontroluje se", table: "Safety") }
    static var chipReview: String { String(localized: "safety.chip.review", defaultValue: "Posuzuje se", table: "Safety") }
    static var chipRejected: String { String(localized: "safety.chip.rejected", defaultValue: "Neschváleno", table: "Safety") }
    static var reasonOffensiveLanguage: String { String(localized: "safety.reason.offensive_language", defaultValue: "Urážlivé výrazy", table: "Safety") }
    static var reasonHarassment: String { String(localized: "safety.reason.harassment", defaultValue: "Obtěžování", table: "Safety") }
    static var reasonHateSpeech: String { String(localized: "safety.reason.hate_speech", defaultValue: "Nenávistné projevy", table: "Safety") }
    static var reasonSexualContent: String { String(localized: "safety.reason.sexual_content", defaultValue: "Sexuální obsah", table: "Safety") }
    static var reasonViolence: String { String(localized: "safety.reason.violence", defaultValue: "Násilí", table: "Safety") }
    static var reasonSelfHarm: String { String(localized: "safety.reason.self_harm", defaultValue: "Sebepoškozování", table: "Safety") }
    static var reasonIllicit: String { String(localized: "safety.reason.illicit", defaultValue: "Nelegální činnost", table: "Safety") }
    static var reasonSpam: String { String(localized: "safety.reason.spam", defaultValue: "Spam", table: "Safety") }
    static var reasonScam: String { String(localized: "safety.reason.scam", defaultValue: "Podvod", table: "Safety") }
    static var reasonSuspiciousLink: String { String(localized: "safety.reason.suspicious_link", defaultValue: "Podezřelý odkaz", table: "Safety") }
    static var reasonManualCheck: String { String(localized: "safety.reason.manual_check", defaultValue: "Vyžaduje ruční kontrolu", table: "Safety") }
    static var reasonTextInImage: String { String(localized: "safety.reason.text_in_image", defaultValue: "Nevhodný text v obrázku", table: "Safety") }
    static var reasonInappropriateImage: String { String(localized: "safety.reason.inappropriate_image", defaultValue: "Nevhodný obrázek", table: "Safety") }
    static var reasonCommunityGuidelines: String { String(localized: "safety.reason.community_guidelines", defaultValue: "Porušení Zásad komunity", table: "Safety") }
    static func reasonLabel(_ reason: String) -> String { String(localized: "safety.reason.label", defaultValue: "Důvod: \(reason)", table: "Safety") }
    static var restrictedTitle: String { String(localized: "safety.restricted.title", defaultValue: "Publikování je omezené", table: "Safety") }
    static func restrictedUntil(_ date: String) -> String { String(localized: "safety.restricted.until", defaultValue: "Publikovat nemůžeš do \(date).", table: "Safety") }
    static var restrictedBan: String { String(localized: "safety.restricted.ban", defaultValue: "Publikování máš dočasně omezené.", table: "Safety") }
    static var restrictedReview: String { String(localized: "safety.restricted.review", defaultValue: "Tvůj účet teď kontroluje moderátorský tým. Do té doby nemůžeš publikovat.", table: "Safety") }
    static var restrictedSuspension: String { String(localized: "safety.restricted.suspension", defaultValue: "Účet je pozastavený.", table: "Safety") }
    static func restrictedSuspensionUntil(_ date: String) -> String { String(localized: "safety.restricted.suspensionUntil", defaultValue: "Účet je pozastavený do \(date).", table: "Safety") }
    static var rateTitle: String { String(localized: "safety.rate.title", defaultValue: "Trochu pomaleji", table: "Safety") }
    static func rateSeconds(_ seconds: Int) -> String { String(localized: "safety.rate.seconds", defaultValue: "Publikuješ moc rychle. Zkus to znovu za \(seconds) s.", table: "Safety") }
    static func rateMinutes(_ minutes: Int) -> String { String(localized: "safety.rate.minutes", defaultValue: "Publikuješ moc rychle. Zkus to znovu za \(minutes) min.", table: "Safety") }
    static var rateLater: String { String(localized: "safety.rate.later", defaultValue: "Publikuješ moc rychle. Zkus to znovu za chvíli.", table: "Safety") }
    static var rejectedInline: String { String(localized: "safety.rejected.inline", defaultValue: "Obsah nesplňuje Zásady komunity Dartiqo.", table: "Safety") }
    static func rejectedInlineReason(_ reason: String) -> String { String(localized: "safety.rejected.inlineReason", defaultValue: "Obsah nesplňuje Zásady komunity Dartiqo (\(reason)).", table: "Safety") }
    static var reportTitlePost: String { String(localized: "safety.report.title.post", defaultValue: "Nahlásit příspěvek", table: "Safety") }
    static var reportTitleComment: String { String(localized: "safety.report.title.comment", defaultValue: "Nahlásit komentář", table: "Safety") }
    static var reportTitleStory: String { String(localized: "safety.report.title.story", defaultValue: "Nahlásit Story", table: "Safety") }
    static var reportTitleProfile: String { String(localized: "safety.report.title.profile", defaultValue: "Nahlásit profil", table: "Safety") }
    static var reportTitleMessage: String { String(localized: "safety.report.title.message", defaultValue: "Nahlásit zprávu", table: "Safety") }
    static var reportQuestion: String { String(localized: "safety.report.question", defaultValue: "Co je špatně?", table: "Safety") }
    static var reportSpam: String { String(localized: "safety.report.reason.spam", defaultValue: "Spam nebo reklama", table: "Safety") }
    static var reportOffensiveLanguage: String { String(localized: "safety.report.reason.offensive_language", defaultValue: "Urážlivé výrazy", table: "Safety") }
    static var reportHarassment: String { String(localized: "safety.report.reason.harassment", defaultValue: "Obtěžování nebo šikana", table: "Safety") }
    static var reportHateSpeech: String { String(localized: "safety.report.reason.hate_speech", defaultValue: "Nenávistné projevy", table: "Safety") }
    static var reportNudity: String { String(localized: "safety.report.reason.nudity", defaultValue: "Nahota nebo sexuální obsah", table: "Safety") }
    static var reportViolence: String { String(localized: "safety.report.reason.violence", defaultValue: "Násilí nebo výhrůžky", table: "Safety") }
    static var reportImpersonation: String { String(localized: "safety.report.reason.impersonation", defaultValue: "Vydává se za někoho jiného", table: "Safety") }
    static var reportScam: String { String(localized: "safety.report.reason.scam", defaultValue: "Podvod", table: "Safety") }
    static var reportOther: String { String(localized: "safety.report.reason.other", defaultValue: "Něco jiného", table: "Safety") }
    static var reportNote: String { String(localized: "safety.report.note", defaultValue: "Poznámka (nepovinné)", table: "Safety") }
    static var reportNotePlaceholder: String { String(localized: "safety.report.note.placeholder", defaultValue: "Chceš k tomu něco dodat?", table: "Safety") }
    static var reportSend: String { String(localized: "safety.report.send", defaultValue: "Odeslat nahlášení", table: "Safety") }
    static var reportAnonymous: String { String(localized: "safety.report.anonymous", defaultValue: "Autor se nedozví, kdo ho nahlásil.", table: "Safety") }
    static var reportDoneTitle: String { String(localized: "safety.report.done.title", defaultValue: "Děkujeme, prověříme to", table: "Safety") }
    static var reportDoneBody: String { String(localized: "safety.report.done.body", defaultValue: "Nahlášení posoudíme podle Zásad komunity Dartiqo. Stav najdeš v Nastavení → Moje nahlášení.", table: "Safety") }
    static var done: String { String(localized: "safety.done", defaultValue: "Hotovo", table: "Safety") }
    static var menuReport: String { String(localized: "safety.menu.report", defaultValue: "Nahlásit", table: "Safety") }
    static var block: String { String(localized: "safety.block", defaultValue: "Zablokovat", table: "Safety") }
    static var unblock: String { String(localized: "safety.unblock", defaultValue: "Odblokovat", table: "Safety") }
    static func blockMenu(_ username: String) -> String { String(localized: "safety.block.menu", defaultValue: "Zablokovat @\(username)", table: "Safety") }
    static func blockTitle(_ username: String) -> String { String(localized: "safety.block.title", defaultValue: "Zablokovat @\(username)?", table: "Safety") }
    static var blockMessage: String { String(localized: "safety.block.message", defaultValue: "Neuvidíte navzájem své příspěvky, Stories ani komentáře a nebude tě moct sledovat. O zablokování se nedozví. Odblokovat jde v Nastavení → Blokované účty.", table: "Safety") }
    static func unblockTitle(_ username: String) -> String { String(localized: "safety.unblock.title", defaultValue: "Odblokovat @\(username)?", table: "Safety") }
    static var unblockMessage: String { String(localized: "safety.unblock.message", defaultValue: "Zase uvidíte navzájem své příspěvky a Stories. Sledování se samo neobnoví.", table: "Safety") }
    static func blockedDone(_ username: String) -> String { String(localized: "safety.block.done", defaultValue: "@\(username) je zablokovaný", table: "Safety") }
    static func unblockedDone(_ username: String) -> String { String(localized: "safety.unblock.done", defaultValue: "@\(username) je odblokovaný", table: "Safety") }
    static var blockedNotice: String { String(localized: "safety.block.notice", defaultValue: "Tenhle účet máš zablokovaný.", table: "Safety") }
    static var hidePost: String { String(localized: "safety.hide.post", defaultValue: "Skrýt tento příspěvek", table: "Safety") }
    static var hideStory: String { String(localized: "safety.hide.story", defaultValue: "Skrýt Story", table: "Safety") }
    static var hiddenPost: String { String(localized: "safety.hidden.post", defaultValue: "Příspěvek je skrytý", table: "Safety") }
    static var hiddenStory: String { String(localized: "safety.hidden.story", defaultValue: "Story je skrytá", table: "Safety") }
    static var undo: String { String(localized: "safety.undo", defaultValue: "Vrátit", table: "Safety") }
    static var storyOptions: String { String(localized: "safety.story.options", defaultValue: "Možnosti Story", table: "Safety") }
    static var settingsStanding: String { String(localized: "safety.settings.standing", defaultValue: "Bezpečnost a stav účtu", table: "Safety") }
    static var settingsBlocked: String { String(localized: "safety.settings.blocked", defaultValue: "Blokované účty", table: "Safety") }
    static var settingsReports: String { String(localized: "safety.settings.reports", defaultValue: "Moje nahlášení", table: "Safety") }
    static var settingsFootnote: String { String(localized: "safety.settings.footnote", defaultValue: "Zásady komunity, stav účtu, nahlášení a blokované účty.", table: "Safety") }
    static var standingGoodTitle: String { String(localized: "safety.standing.good.title", defaultValue: "Účet je v pořádku", table: "Safety") }
    static var standingGoodBody: String { String(localized: "safety.standing.good.body", defaultValue: "Nemáš žádná aktivní omezení.", table: "Safety") }
    static var standingLimitedTitle: String { String(localized: "safety.standing.limited.title", defaultValue: "Účet má omezení", table: "Safety") }
    static var standingLimitedBody: String { String(localized: "safety.standing.limited.body", defaultValue: "Některé funkce teď nemůžeš používat. Podrobnosti jsou níž.", table: "Safety") }
    static var standingStrikes: String { String(localized: "safety.standing.strikes", defaultValue: "Aktivní prohřešky", table: "Safety") }
    static var standingRestrictions: String { String(localized: "safety.standing.restrictions", defaultValue: "Aktivní omezení", table: "Safety") }
    static var standingHistory: String { String(localized: "safety.standing.history", defaultValue: "Historie prohřešků", table: "Safety") }
    static var standingAppeals: String { String(localized: "safety.standing.appeals", defaultValue: "Žádosti o přezkum", table: "Safety") }
    static var standingNoHistory: String { String(localized: "safety.standing.noHistory", defaultValue: "Zatím žádné prohřešky.", table: "Safety") }
    static var standingNoAppeals: String { String(localized: "safety.standing.noAppeals", defaultValue: "Zatím žádné žádosti.", table: "Safety") }
    static func standingEnds(_ date: String) -> String { String(localized: "safety.standing.ends", defaultValue: "Končí \(date)", table: "Safety") }
    static var standingNoEnd: String { String(localized: "safety.standing.noEnd", defaultValue: "Bez data konce", table: "Safety") }
    static func standingExpires(_ date: String) -> String { String(localized: "safety.standing.expires", defaultValue: "Vyprší \(date)", table: "Safety") }
    static func standingCreated(_ date: String) -> String { String(localized: "safety.standing.created", defaultValue: "Uděleno \(date)", table: "Safety") }
    static func standingSent(_ date: String) -> String { String(localized: "safety.standing.sent", defaultValue: "Odesláno \(date)", table: "Safety") }
    static var restrictionPublishBan: String { String(localized: "safety.restriction.publishBan", defaultValue: "Zákaz publikování", table: "Safety") }
    static var restrictionAccountReview: String { String(localized: "safety.restriction.accountReview", defaultValue: "Kontrola účtu", table: "Safety") }
    static var restrictionSuspension: String { String(localized: "safety.restriction.suspension", defaultValue: "Pozastavení účtu", table: "Safety") }
    static var strikeActive: String { String(localized: "safety.strike.active", defaultValue: "Aktivní", table: "Safety") }
    static var strikeExpired: String { String(localized: "safety.strike.expired", defaultValue: "Vypršel", table: "Safety") }
    static var strikeOverturned: String { String(localized: "safety.strike.overturned", defaultValue: "Zrušený", table: "Safety") }
    static var linksTitle: String { String(localized: "safety.links.title", defaultValue: "Pravidla a kontakt", table: "Safety") }
    static var linkGuidelines: String { String(localized: "safety.link.guidelines", defaultValue: "Zásady komunity", table: "Safety") }
    static var linkTerms: String { String(localized: "safety.link.terms", defaultValue: "Podmínky použití", table: "Safety") }
    static var linkPrivacy: String { String(localized: "safety.link.privacy", defaultValue: "Ochrana soukromí", table: "Safety") }
    static var linkContact: String { String(localized: "safety.link.contact", defaultValue: "Napsat nám", table: "Safety") }
    static var transparencyTitle: String { String(localized: "safety.transparency.title", defaultValue: "Jak moderujeme", table: "Safety") }
    static var transparencyAutomated: String { String(localized: "safety.transparency.automated", defaultValue: "Příspěvky, komentáře, Stories a profily se po odeslání automaticky kontrolují podle Zásad komunity. Nejasné případy posuzuje člověk z našeho týmu.", table: "Safety") }
    static var transparencyManual: String { String(localized: "safety.transparency.manual", defaultValue: "Obsah kontroluje náš moderátorský tým podle Zásad komunity.", table: "Safety") }
    static func transparencyProvider(_ provider: String) -> String { String(localized: "safety.transparency.provider", defaultValue: "Při automatické kontrole využíváme i službu \(provider).", table: "Safety") }
    static var transparencyAppeal: String { String(localized: "safety.transparency.appeal", defaultValue: "Proti každému rozhodnutí se můžeš odvolat.", table: "Safety") }
    static var loadFailed: String { String(localized: "safety.load.failed", defaultValue: "Nepodařilo se načíst", table: "Safety") }
    static var retry: String { String(localized: "safety.retry", defaultValue: "Zkusit znovu", table: "Safety") }
    static var signIn: String { String(localized: "safety.signIn", defaultValue: "Přihlas se k účtu Dartiqo.", table: "Safety") }
    static var blockedEmptyTitle: String { String(localized: "safety.blocked.empty.title", defaultValue: "Nikoho neblokuješ", table: "Safety") }
    static var blockedEmptyBody: String { String(localized: "safety.blocked.empty.body", defaultValue: "Zablokovat hráče můžeš na jeho profilu nebo v nabídce ⋯ u příspěvku.", table: "Safety") }
    static var reportsEmptyTitle: String { String(localized: "safety.reports.empty.title", defaultValue: "Žádná nahlášení", table: "Safety") }
    static var reportsEmptyBody: String { String(localized: "safety.reports.empty.body", defaultValue: "Příspěvek, komentář, Story nebo profil nahlásíš v nabídce ⋯, zprávu podržením.", table: "Safety") }
    static var reportStatusInReview: String { String(localized: "safety.report.status.in_review", defaultValue: "Prověřujeme", table: "Safety") }
    static var reportStatusActionTaken: String { String(localized: "safety.report.status.action_taken", defaultValue: "Zakročili jsme", table: "Safety") }
    static var reportStatusNoViolation: String { String(localized: "safety.report.status.no_violation", defaultValue: "Bez porušení", table: "Safety") }
    static var targetPost: String { String(localized: "safety.target.post", defaultValue: "Příspěvek", table: "Safety") }
    static var targetComment: String { String(localized: "safety.target.comment", defaultValue: "Komentář", table: "Safety") }
    static var targetStory: String { String(localized: "safety.target.story", defaultValue: "Story", table: "Safety") }
    static var targetProfile: String { String(localized: "safety.target.profile", defaultValue: "Profil", table: "Safety") }
    static var targetMessage: String { String(localized: "safety.target.message", defaultValue: "Zpráva", table: "Safety") }
}
