import AVFoundation
import SwiftUI

/// Owns playback for the whole app: queue, current track, play/pause/next/seek,
/// and progress. SoundCloud stream URLs are resolved to real HLS playlists first,
/// because the api-v2 /stream endpoint returns JSON (and needs the client id)
/// instead of raw media — playing it directly is why music never started.
@MainActor
final class PlayerManager: ObservableObject {
    @Published var currentTrack: SCTrack?
    @Published var isPlaying = false
    @Published var queue: [SCTrack] = []
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    @Published var errorMessage: String?

    private let player = AVPlayer()
    private var timeObserver: Any?

    init() {
        // Route audio to the speaker so music actually plays.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.mixWithOthers])
        try? session.setActive(true)

        // Auto-advance to the next track when the current one ends.
        NotificationCenter.default.addObserver(
            forName: AVPlayerItem.didPlayToEndTimeNotification,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.next() }
        }
    }

    /// Start playback of a list of tracks beginning at `start`.
    func playQueue(_ tracks: [SCTrack], start: SCTrack) {
        queue = tracks
        Task { await load(start) }
    }

    /// Resolve the SoundCloud stream and play it.
    func load(_ track: SCTrack) async {
        currentTrack = track
        errorMessage = nil
        currentTime = 0
        duration = Double(track.durationMs) / 1000.0

        guard let stream = track.streamUrl else {
            isPlaying = false
            errorMessage = "This track can't be streamed right now."
            return
        }
        guard let playable = await Self.resolveStream(stream) else {
            isPlaying = false
            errorMessage = "Couldn't load the stream. Tap the track to try again."
            return
        }
        guard let url = URL(string: playable) else {
            isPlaying = false
            errorMessage = "Couldn't load the stream."
            return
        }

        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)
        startProgressObservation(for: item)
        player.play()
        isPlaying = true
    }

    /// SoundCloud's /stream endpoint returns JSON {"url": "...m3u8..."} and
    /// requires the client id. Fetch it and pull out the real HLS playlist URL.
    private static func resolveStream(_ stream: String) async -> String? {
        var target = stream
        if !target.lowercase().contains("client_id") {
            target += (target.contains("?") ? "&" : "?") + "client_id=" + SoundCloudAPI.currentClientId
        }
        guard let url = URL(string: target) else { return nil }
        var req = URLRequest(url: url)
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
                     forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req) else { return nil }
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let inner = json["url"] as? String {
            return inner
        }
        return nil
    }

    private func startProgressObservation(for item: AVPlayerItem) {
        if let existing = timeObserver {
            player.removeTimeObserver(existing)
        }
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.25, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            Task { @MainActor in
                guard let self else { return }
                self.currentTime = max(0, time.seconds)
                let itemDuration = item.duration.seconds
                if itemDuration.isFinite && itemDuration > 0 {
                    self.duration = itemDuration
                }
            }
        }
    }

    func togglePlay() {
        guard currentTrack != nil else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
    }

    func next() {
        guard let current = currentTrack,
              let idx = queue.firstIndex(where: { $0.id == current.id }),
              idx + 1 < queue.count
        else { return }
        Task { await load(queue[idx + 1]) }
    }

    func previous() {
        guard let current = currentTrack,
              let idx = queue.firstIndex(where: { $0.id == current.id }),
              idx > 0
        else { return }
        Task { await load(queue[idx - 1]) }
    }

    func seek(to seconds: Double) {
        player.seek(to: CMTime(seconds: seconds, preferredTimescale: 600))
        currentTime = seconds
    }
}

/// Persists liked tracks in UserDefaults so Likes survive app restarts.
final class LikeStore: ObservableObject {
    @Published private(set) var liked: [SCTrack] = []

    private let key = "likedTracks_v1"

    init() { load() }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let tracks = try? JSONDecoder().decode([SCTrack].self, from: data)
        else { return }
        liked = tracks
    }

    private func save() {
        if let data = try? JSONEncoder().encode(liked) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func isLiked(_ trackId: Int) -> Bool {
        liked.contains { $0.id == trackId }
    }

    func toggle(_ track: SCTrack) {
        if let idx = liked.firstIndex(where: { $0.id == track.id }) {
            liked.remove(at: idx)
        } else {
            liked.insert(track, at: 0)
        }
        save()
    }
}