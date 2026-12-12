import Foundation

/// Co udělá klepnutí na vrstvu v přehrávači Story.
nonisolated enum StoryLayerAction: Equatable {
    /// Otevře profil nebo štítek (přehrávač se zavře).
    case open(SocialLink)
    /// Sheet s plnou kartou zápasu.
    case showMatch(SocialMatchCard)
    /// Sheet s plnou kartou úspěchu nebo rekordu.
    case showAchievement(SocialAchievement)
    /// Vrstva na klepnutí nereaguje.
    case none

    static func of(_ layer: SocialStoryLayer, authorPublicId: String) -> StoryLayerAction {
        switch layer.content {
        case .mention(_, let publicId): .open(.user(publicId))
        case .hashtag(let tag): .open(.tag(tag))
        case .playWithMe: .open(.user(authorPublicId))
        case .match(let match): .showMatch(match)
        case .achievement(let achievement), .record(let achievement): .showAchievement(achievement)
        case .text, .location, .time, .emoji, .unsupported: .none
        }
    }
}
