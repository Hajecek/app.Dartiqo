import Foundation
import SwiftUI

/// Typ šipek turnaje.
nonisolated enum TournamentDartType: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case steel = "STEEL", soft = "SOFT", both = "BOTH", unknown = "UNKNOWN"

    var id: String { rawValue }

    init(from decoder: Decoder) throws {
        self = TournamentDartType(rawValue: (try? decoder.singleValueContainer().decode(String.self)) ?? "") ?? .unknown
    }

    var title: String {
        switch self {
        case .steel: "STEEL"
        case .soft: "SOFT"
        case .both: "STEEL + SOFT"
        case .unknown: "Typ neuveden"
        }
    }

    var color: Color {
        switch self {
        case .steel: Color(red: 0.22, green: 0.62, blue: 1)
        case .soft: Color(red: 0.96, green: 0.36, blue: 0.78)
        case .both: Color(red: 0.62, green: 0.48, blue: 1)
        case .unknown: Color(white: 0.55)
        }
    }
}

/// Účast hráče v Dartiqo (není to registrace u pořadatele).
nonisolated enum TournamentAttendance: String, Codable, Hashable, Sendable {
    case going, interested
}

nonisolated enum TournamentChannel: String, Sendable {
    case comment, chat
}

nonisolated struct TournamentCoordinate: Equatable, Hashable, Sendable {
    var lat: Double
    var lng: Double
}

/// Výřez mapy (min/max šířka a délka).
nonisolated struct TournamentBox: Equatable, Sendable {
    var minLat: Double, minLng: Double, maxLat: Double, maxLng: Double
    var query: String { String(format: "%.4f,%.4f,%.4f,%.4f", minLat, minLng, maxLat, maxLng) }
}

/// Turnaj: karta v seznamu i plný detail (detailní pole jsou v seznamu `nil`).
struct Tournament: Decodable, Identifiable, Hashable, Sendable {
    struct Source: Decodable, Hashable, Sendable {
        var host: String
        var url: String
        var type: String?
        var lastSeenAt: String?
    }
    struct Organizer: Decodable, Hashable, Sendable {
        var name: String
        var verified: Bool?
        var website: String?
    }
    struct Change: Decodable, Hashable, Sendable {
        var field: String
        var old: String?
        var new: String?
        var origin: String?
        var at: String?
    }
    struct Friend: Decodable, Hashable, Sendable {
        var user: SocialAuthor
        var status: TournamentAttendance
    }
    struct Update: Decodable, Hashable, Sendable {
        var body: String
        var at: String
    }

    var id: String
    var title: String
    var dartType: TournamentDartType
    var category: String?
    var categoryLabel: String?
    var status: String
    var startDate: String?
    var endDate: String?
    var startTime: String?
    var timeTbd: Bool?
    var timezone: String?
    var countryCode: String?
    var region: String?
    var city: String?
    var venueName: String?
    var lat: Double?
    var lng: Double?
    var geoPrecision: String?
    var distanceKm: Double?
    var entryFee: Double?
    var currency: String?
    var availability: String?
    var isNew: Bool?
    var source: Source?
    var lastVerifiedAt: String?
    var saved: Bool?
    var myStatus: TournamentAttendance?
    var goingCount: Int?
    var interestedCount: Int?

    // Detail
    var description: String?
    var gameFormat: String?
    var rules: String?
    var registrationTime: String?
    var registrationDeadline: String?
    var street: String?
    var postalCode: String?
    var address: String?
    var maxPlayers: Int?
    var prizeMoney: String?
    var registrationUrl: String?
    var websiteUrl: String?
    var contact: String?
    var organizer: Organizer?
    var statusReason: String?
    var verification: String?
    var directionsUrl: String?
    var posterUrl: String?
    var calendarUrl: String?
    var shareUrl: String?
    var sources: [Source]?
    var changes: [Change]?
    var friends: [Friend]?
    var updates: [Update]?
    var canEdit: Bool?
    var claim: String?
    var commentCount: Int?

    var isCancelled: Bool { status == "cancelled" }
    var isPostponed: Bool { status == "postponed" }
    var isUpdated: Bool { status == "updated" }
    var coordinate: TournamentCoordinate? { lat.flatMap { la in lng.map { TournamentCoordinate(lat: la, lng: $0) } } }

    var start: Date? { startDate.flatMap(HubFormat.day) }

    /// „Sobota 19. 12. · 14:00“ nebo „… · Čas bude upřesněn“.
    var whenText: String {
        guard let start else { return "Termín bude upřesněn" }
        var text = HubFormat.longDay(start)
        if let end = endDate.flatMap(HubFormat.day), end != start {
            text += " – " + HubFormat.shortDay(end)
        }
        text += " · " + (startTime ?? "Čas bude upřesněn")
        return text
    }

    var placeText: String {
        [venueName, city].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ").nilIfEmpty ?? "Místo bude upřesněno"
    }

    var feeText: String? {
        guard let entryFee else { return nil }
        let number = entryFee.rounded() == entryFee ? String(Int(entryFee)) : String(format: "%.2f", entryFee).replacingOccurrences(of: ".", with: ",")
        return "\(number) \(currency ?? "")".trimmingCharacters(in: .whitespaces)
    }

    @MainActor var statusBadge: (text: String, color: Color)? {
        switch status {
        case "cancelled": ("ZRUŠENO", Theme.negative)
        case "postponed": ("ODLOŽENO", Theme.warning)
        case "updated": ("ZMĚNA", Theme.warning)
        default: isNew == true ? ("NOVÉ", Theme.positive) : nil
        }
    }
}

struct TournamentPage: Decodable, Sendable {
    var items: [Tournament]
    var total: Int
    var nextOffset: Int?
}

struct TournamentMapPage: Decodable, Sendable {
    var items: [Tournament]
    var total: Int
    var withoutLocation: Int
}

struct TournamentHomeSections: Decodable, Sendable {
    struct Sections: Decodable, Sendable {
        var recommended: [Tournament]
        var nearby: [Tournament]
        var weekend: [Tournament]
        var upcoming: [Tournament]
        var new: [Tournament]
    }
    var sections: Sections
    var radarEnabled: Bool
}

struct TournamentMine: Decodable, Sendable {
    struct Submitted: Decodable, Identifiable, Sendable {
        var id: String
        var title: String
        var startDate: String?
        var city: String?
        var status: String
        var statusReason: String?
    }
    var attending: [Tournament]
    var submitted: [Submitted]
    var managed: [Tournament]
}

nonisolated struct TournamentMeta: Decodable, Sendable {
    struct Option: Decodable, Hashable, Identifiable, Sendable {
        var key: String
        var label: String
        var id: String { key }
    }
    struct Country: Decodable, Hashable, Sendable {
        var code: String
        var name: String
        var regions: [String]
    }
    var categories: [Option]
    var radii: [Int]
    var countries: [Country]
    var reportReasons: [Option]
}

struct TournamentComment: Decodable, Identifiable, Hashable, Sendable {
    var id: String
    var cursor: Int
    var body: String
    var author: SocialAuthor?
    var mine: Bool
    var createdAt: String
}

/// Preference Tournament Radaru.
nonisolated struct TournamentRadar: Codable, Equatable, Sendable {
    var enabled: Bool
    var homeLabel: String?
    var homeLat: Double?
    var homeLng: Double?
    var maxDistanceKm: Int?
    var dartType: String
    var weekdays: Int
    var maxEntryFee: Double?
    var categories: [String]
    var countries: [String]
    var notifyNew: Bool
    var notifyChanges: Bool
    var notifyReminders: Bool
    var notifyDeadlines: Bool
    var notifyFriends: Bool
    var timezone: String
    var quietFrom: Int?
    var quietTo: Int?

    var payload: [String: Any] {
        var p: [String: Any] = [
            "enabled": enabled, "dartType": dartType, "weekdays": weekdays, "categories": categories, "countries": countries,
            "notifyNew": notifyNew, "notifyChanges": notifyChanges, "notifyReminders": notifyReminders,
            "notifyDeadlines": notifyDeadlines, "notifyFriends": notifyFriends, "timezone": TimeZone.current.identifier,
        ]
        p["homeLabel"] = homeLabel ?? NSNull()
        p["homeLat"] = homeLat ?? NSNull()
        p["homeLng"] = homeLng ?? NSNull()
        p["maxDistanceKm"] = maxDistanceKm ?? NSNull()
        p["maxEntryFee"] = maxEntryFee ?? NSNull()
        p["quietFrom"] = quietFrom ?? NSNull()
        p["quietTo"] = quietTo ?? NSNull()
        return p
    }
}

struct TournamentFinderResult: Decodable, Sendable {
    struct Web: Decodable, Sendable {
        var ran: Bool
        var imported: Int
        var note: String?
    }
    var interpretation: String
    var items: [Tournament]
    var total: Int
    var web: Web?
}

/// Formulář turnaje (návrh hráče, sken plakátu, úprava organizátorem). Klíče odpovídají serveru (camelCase).
nonisolated struct TournamentForm: Codable, Equatable, Sendable {
    var title: String? = nil
    var description: String? = nil
    var dartType: String? = "UNKNOWN"
    var category: String? = nil
    var gameFormat: String? = nil
    var rules: String? = nil
    var startDate: String? = nil
    var endDate: String? = nil
    var startTime: String? = nil
    var registrationTime: String? = nil
    var registrationDeadline: String? = nil
    var countryCode: String? = nil
    var region: String? = nil
    var district: String? = nil
    var city: String? = nil
    var venueName: String? = nil
    var street: String? = nil
    var postalCode: String? = nil
    var organizerName: String? = nil
    var websiteUrl: String? = nil
    var contactPublic: String? = nil
    var registrationUrl: String? = nil
    var entryFee: Double? = nil
    var currency: String? = nil
    var maxPlayers: Int? = nil
    var prizeMoney: String? = nil
    var availability: String? = "unknown"
    var sourceUrl: String? = nil

    init() {}

    init(_ t: Tournament) {
        title = t.title
        description = t.description
        dartType = t.dartType.rawValue
        category = t.category
        gameFormat = t.gameFormat
        rules = t.rules
        startDate = t.startDate
        endDate = t.endDate
        startTime = t.startTime
        registrationTime = t.registrationTime
        registrationDeadline = t.registrationDeadline
        countryCode = t.countryCode
        region = t.region
        city = t.city
        venueName = t.venueName
        street = t.street
        postalCode = t.postalCode
        organizerName = t.organizer?.name
        websiteUrl = t.websiteUrl
        contactPublic = t.contact
        registrationUrl = t.registrationUrl
        entryFee = t.entryFee
        currency = t.currency
        maxPlayers = t.maxPlayers
        prizeMoney = t.prizeMoney
        availability = t.availability
    }

    /// Tělo pro server: všechna pole, prázdná i neznámá jako null (vymazané pole se tak při úpravě opravdu smaže).
    var payload: [String: Any] {
        var out: [String: Any] = [:]
        for child in Mirror(reflecting: self).children {
            guard let key = child.label else { continue }
            let unwrapped = Mirror(reflecting: child.value)
            let value: Any? = unwrapped.displayStyle == .optional ? unwrapped.children.first?.value : child.value
            switch value {
            case let text as String:
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                out[key] = trimmed.isEmpty ? NSNull() : trimmed
            case let number as Double: out[key] = number
            case let number as Int: out[key] = number
            default: out[key] = NSNull()
            }
        }
        return out
    }

    /// Minimum pro odeslání: název, datum a město.
    var isSubmittable: Bool {
        !(title ?? "").trimmingCharacters(in: .whitespaces).isEmpty && startDate != nil && !(city ?? "").trimmingCharacters(in: .whitespaces).isEmpty
    }
}

nonisolated struct TournamentScanResult: Decodable, Sendable {
    var facts: TournamentForm
    var posterToken: String?
    var candidates: [TournamentForm]?
    var notice: String?
}

nonisolated struct TournamentSubmitResult: Decodable, Sendable {
    var status: String
    var tournamentId: String?
    var message: String
}

/// Filtry hledání (sdílí Objevit, Mapa i Kalendář).
nonisolated struct TournamentFilter: Equatable, Sendable {
    enum When: String, CaseIterable, Identifiable, Sendable {
        case any = "", weekend, week, month, new
        var id: String { rawValue }
        var title: String {
            switch self {
            case .any: "Kdykoli"
            case .weekend: "Tento víkend"
            case .week: "Tento týden"
            case .month: "Tento měsíc"
            case .new: "Nově přidané"
            }
        }
    }

    var text = ""
    var type: TournamentDartType? = nil
    var country: String? = nil
    var region: String? = nil
    var city = ""
    var category: String? = nil
    var maxFee: Double? = nil
    var when: When = .any
    var near: TournamentCoordinate? = nil
    /// km, `nil` = bez omezení.
    var radius: Int? = nil
    var sort = "date"
    var includeCancelled = true

    static let radii: [Int?] = [10, 25, 50, 100, 250, nil]

    var activeCount: Int {
        [type != nil, country != nil, region != nil, !city.isEmpty, category != nil, maxFee != nil, when != .any, radius != nil]
            .filter { $0 }.count
    }

    func query(offset: Int) -> [String: String] {
        var q: [String: String] = ["sort": sort, "offset": String(offset), "limit": "30", "cancelled": includeCancelled ? "1" : "0"]
        if !text.isEmpty { q["q"] = text }
        if let type { q["type"] = type.rawValue }
        if let country { q["country"] = country }
        if let region { q["region"] = region }
        if !city.isEmpty { q["city"] = city }
        if let category { q["category"] = category }
        if let maxFee { q["maxFee"] = String(maxFee) }
        if when != .any { q["when"] = when.rawValue }
        if let near {
            q["lat"] = String(near.lat)
            q["lng"] = String(near.lng)
            if let radius { q["radius"] = String(radius) }
        }
        return q
    }
}

nonisolated enum HubFormat {
    /// DateFormatter je od iOS 7 bezpečný pro více vláken.
    private static let iso: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Europe/Prague")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func day(_ text: String) -> Date? { iso.date(from: String(text.prefix(10))) }
    static func isoDay(_ date: Date) -> String { iso.string(from: date) }

    static func longDay(_ date: Date) -> String {
        let weekday = date.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "cs_CZ")))
        return weekday.prefix(1).uppercased() + weekday.dropFirst() + " " + shortDay(date)
    }

    static func shortDay(_ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents(in: TimeZone(identifier: "Europe/Prague")!, from: date)
        let year = c.year ?? 0
        let thisYear = Calendar.current.component(.year, from: .now)
        return "\(c.day ?? 0). \(c.month ?? 0)." + (year != thisYear ? " \(year)" : "")
    }

    static func distance(_ km: Double) -> String {
        km < 10 ? String(format: "%.1f km", km).replacingOccurrences(of: ".", with: ",") : "\(Int(km.rounded())) km"
    }

    static func relative(_ iso8601: String) -> String {
        guard let date = ISO8601DateFormatter().date(from: iso8601) else { return "" }
        return date.formatted(.relative(presentation: .named).locale(Locale(identifier: "cs_CZ")))
    }
}

/// Turnaj sdílený do zpráv, feedu nebo Story (Tournament Message Card). Stav doplňuje server živě.
nonisolated struct SocialTournamentShare: Codable, Equatable, Hashable, Sendable {
    struct Box: Codable { var tournament: SocialTournamentShare }

    var id: String
    var title: String
    var dartType: TournamentDartType
    var startDate: String?
    var endDate: String?
    var startTime: String?
    var city: String?
    var venueName: String?
    var countryCode: String?
    /// Stav turnaje; `unavailable` = už není veřejný.
    var status: String

    var isUnavailable: Bool { status == "unavailable" }

    var whenText: String {
        guard let date = startDate.flatMap(HubFormat.day) else { return "Termín bude upřesněn" }
        return HubFormat.longDay(date) + " · " + (startTime ?? "Čas bude upřesněn")
    }

    var placeText: String {
        [venueName, city].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ").nilIfEmpty ?? "Místo bude upřesněno"
    }

    var statusText: String? {
        switch status {
        case "cancelled": "Zrušeno"
        case "postponed": "Odloženo"
        case "updated": "Změna termínu nebo místa"
        case "unavailable": "Turnaj už není dostupný"
        default: nil
        }
    }
}
