import Foundation

/// Talks to SoundCloud's private API v2 (the same API the official apps use).
/// The client id is scraped live from soundcloud.com so it never goes stale.
enum SoundCloudAPI {
    /// Fallback id, used only if the live scrape fails.
    static let fallbackClientId = "KKzJxmw11tYpCs6T24P4uUYhqmjalG6M"

    nonisolated(unsafe) private static var clientId = fallbackClientId

    private static let userAgent =
        "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15"

    /// Scrape a fresh client id out of soundcloud.com's HTML.
    static func refreshClientId() async {
        guard let url = URL(string: "https://soundcloud.com") else { return }
        var req = URLRequest(url: url)
        req.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let html = String(data: data, encoding: .utf8),
              let regex = try? NSRegularExpression(pattern: "\"clientId\":\"([A-Za-z0-9_-]{20,})\""),
              let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
              let range = Range(match.range(at: 1), in: html)
        else { return }
        clientId = String(html[range])
    }

    private static func apiURL(path: String, params: [String: String]) -> URL {
        var comps = URLComponents(string: "https://api-v2.soundcloud.com" + path)
        var items = params
        items["client_id"] = clientId
        var queryItems: [URLQueryItem] = []
        for (key, value) in items {
            queryItems.append(URLQueryItem(name: key, value: value))
        }
        comps?.queryItems = queryItems
        return comps?.url ?? URL(string: "https://api-v2.soundcloud.com")!
    }

    /// GET + decode, retrying once with a refreshed client id on 401/403.
    private static func fetchJSON<T: Decodable>(
        path: String, params: [String: String]
    ) async throws -> T {
        var url = apiURL(path: path, params: params)
        for attempt in 0..<2 {
            var req = URLRequest(url: url)
            req.setValue(userAgent, forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: req)
            if let http = response as? HTTPURLResponse,
               (http.statusCode == 401 || http.statusCode == 403), attempt == 0 {
                await refreshClientId()
                url = apiURL(path: path, params: params)
                continue
            }
            return try JSONDecoder().decode(T.self, from: data)
        }
        throw URLError(.badServerResponse)
    }

    // MARK: Public endpoints

    static func searchTracks(_ query: String, limit: Int = 30) async throws -> [SCTrack] {
        let resp: SCSearchResponse = try await fetchJSON(
            path: "/search/tracks",
            params: ["q": query, "limit": String(limit)]
        )
        return resp.collection ?? []
    }

    static func searchUsers(_ query: String, limit: Int = 30) async throws -> [SCUser] {
        let resp: SCUserSearchResponse = try await fetchJSON(
            path: "/search/users",
            params: ["q": query, "limit": String(limit)]
        )
        return resp.collection ?? []
    }

    /// All tracks uploaded by a user (newest first).
    static func userTracks(_ userId: Int, limit: Int = 50) async throws -> [SCTrack] {
        let resp: SCSearchResponse = try await fetchJSON(
            path: "/users/\(userId)/tracks",
            params: ["limit": String(limit)]
        )
        return resp.collection ?? []
    }

    /// Home feed sections built from working search queries.
    /// (SoundCloud's old /charts endpoint is dead, so we assemble a feed.)
    static func homeFeed() async throws -> [(String, [SCTrack])] {
        async let latest = searchTracks("", limit: 20)          // newest uploads
        async let hiphop = searchTracks("hip hop", limit: 20)
        async let electronic = searchTracks("electronic", limit: 20)
        async let rock = searchTracks("rock", limit: 20)
        return [
            ("Latest on SoundCloud", try await latest),
            ("Hip-Hop & Rap", try await hiphop),
            ("Electronic", try await electronic),
            ("Rock", try await rock),
        ]
    }
}