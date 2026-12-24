import AVFoundation
import SwiftUI

/// Owns playback for the whole app: queue, current track, play/pause/next.
@MainActor
final class PlayerManager: ObservableObject {
    @Published var currentTrack: SCTrack?
    @Published var isPlaying = false
    @Published var queue: [SCTrack] = []

    private let player = AVPlayer()

    /// Start playback of a list of tracks beginning at `start`.
    func playQueue(_ tracks: [SCTrack], start: SCTrack) {
        queue = tracks
        load(start)
    }

    func load(_ track: SCTrack) {
        currentTrack = track
        guard let stream = track.streamUrl, let url = URL(string: stream) else {
            isPlaying = false
            return
        }
        player.replaceCurrentItem(with: AVPlayerItem(url: url))
        player.play()
        isPlaying = true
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
        load(queue[idx + 1])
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