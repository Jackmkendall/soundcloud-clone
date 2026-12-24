import SwiftUI

/// Track detail: big artwork, metadata, description, like + play buttons,
/// and a "More from <username>" section.
struct TrackDetailView: View {
    let track: SCTrack
    @EnvironmentObject var player: PlayerManager
    @EnvironmentObject var likes: LikeStore
    @EnvironmentObject var auth: AuthManager
    @State private var moreTracks: [SCTrack] = []
    @State private var isLoadingMore = true

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Group {
                    if let urlString = track.artworkUrl, let u = URL(string: urlString) {
                        AsyncImage(url: u) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Theme.card
                        }
                    } else {
                        Theme.card
                    }
                }
                .frame(width: 220, height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.top, 20)

                VStack(spacing: 6) {
                    Text(track.title)
                        .font(.title2.bold())
                        .foregroundColor(Theme.textPrimary)
                        .multilineTextAlignment(.center)
                    Text(track.user.username)
                        .font(.headline)
                        .foregroundColor(Theme.textSecondary)
                    if !track.durationText.isEmpty {
                        Text(track.durationText)
                            .font(.caption)
                            .foregroundColor(Theme.textSecondary)
                    }
                }

                if let description = track.description, !description.isEmpty {
                    Text(description)
                        .font(.system(size: 14))
                        .foregroundColor(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                HStack(spacing: 40) {
                    Button {
                        toggleLike()
                    } label: {
                        Image(systemName: likes.isLiked(track.id) ? "heart.fill" : "heart")
                            .font(.title2)
                            .foregroundColor(likes.isLiked(track.id) ? Theme.orange : Theme.textSecondary)
                    }
                    .buttonStyle(.plain)

                    Button {
                        player.playQueue([track], start: track)
                    } label: {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 64))
                            .foregroundColor(Theme.orange)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 8)

                VStack(alignment: .leading, spacing: 8) {
                    Text("More from \(track.user.username)")
                        .font(.title3.bold())
                        .foregroundColor(Theme.textPrimary)
                        .padding(.horizontal)
                    if isLoadingMore {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else if !moreTracks.isEmpty {
                        LazyVStack(spacing: 0) {
                            ForEach(moreTracks) { t in
                                TrackRow(track: t)
                                    .padding(.horizontal)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.bottom, 30)
        }
        .background(Theme.background)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: SCTrack.self) { t in
            TrackDetailView(track: t)
        }
        .task {
            isLoadingMore = true
            moreTracks = (try? await SoundCloudAPI.userTracks(track.user.id)) ?? []
            moreTracks.removeAll { $0.id == track.id }
            isLoadingMore = false
        }
    }

    /// Like locally first, then sync with SoundCloud when signed in.
    private func toggleLike() {
        likes.toggle(track)
        guard let token = auth.token else { return }
        let nowLiked = likes.isLiked(track.id)
        Task { _ = await SoundCloudAPI.setTrackLiked(trackId: track.id, liked: nowLiked, token: token) }
    }
}