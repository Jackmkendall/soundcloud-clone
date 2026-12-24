import Foundation

/// A SoundCloud user.
struct SCUser: Codable, Identifiable, Hashable {
    let id: Int
    let username: String
    let avatarUrl: String?

    private enum CodingKeys: String, CodingKey {
        case id, username
        case avatarUrl = "avatar_url"
    }
}

/// A SoundCloud track, including a playable HLS stream URL.
struct SCTrack: Codable, Identifiable {
    let id: Int
    let title: String
    let user: SCUser
    let durationMs: Int
    let artworkUrl: String?
    let permalinkUrl: String?
    let streamUrl: String?
    let description: String?

    private enum CodingKeys: String, CodingKey {
        case id, title, user, media, streamUrl, description
        case durationMs = "duration"
        case artworkUrl = "artwork_url"
        case permalinkUrl = "permalink_url"
    }

    private struct Media: Codable {
        struct Transcoding: Codable {
            let url: String?
        }
        let transcodings: [Transcoding]?
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        title = (try? c.decode(String.self, forKey: .title)) ?? "Untitled"
        user = try c.decode(SCUser.self, forKey: .user)
        durationMs = (try? c.decode(Int.self, forKey: .durationMs)) ?? 0
        artworkUrl = try? c.decodeIfPresent(String.self, forKey: .artworkUrl)
        permalinkUrl = try? c.decodeIfPresent(String.self, forKey: .permalinkUrl)
        description = try? c.decodeIfPresent(String.self, forKey: .description)
        let media = try? c.decode(Media.self, forKey: .media)
        streamUrl = (try? c.decodeIfPresent(String.self, forKey: .streamUrl))
            ?? media?.transcodings?
                .first(where: { $0.url?.contains("/stream/hls") == true })?.url
            ?? media?.transcodings?.first?.url
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(user, forKey: .user)
        try c.encode(durationMs, forKey: .durationMs)
        try c.encodeIfPresent(artworkUrl, forKey: .artworkUrl)
        try c.encodeIfPresent(permalinkUrl, forKey: .permalinkUrl)
        try c.encodeIfPresent(streamUrl, forKey: .streamUrl)
        try c.encodeIfPresent(description, forKey: .description)
    }

    /// e.g. "3:45" — empty when duration is unknown.
    var durationText: String {
        guard durationMs > 0 else { return "" }
        let total = durationMs / 1000
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

/// Tracks are compared by id so they can drive navigationDestination.
extension SCTrack: Hashable {
    private static func == (lhs: SCTrack, rhs: SCTrack) -> Bool {
        lhs.id == rhs.id
    }
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

struct SCSearchResponse: Codable {
    let collection: [SCTrack]?
}

struct SCUserSearchResponse: Codable {
    let collection: [SCUser]?
}