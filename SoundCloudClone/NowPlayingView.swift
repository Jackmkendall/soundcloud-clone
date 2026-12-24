import SwiftUI

/// Full-screen player: artwork, title, user, play/pause, next, like.
struct NowPlayingView: View {
    @EnvironmentObject var player: PlayerManager
    @EnvironmentObject var likes: LikeStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        guard let track = player.currentTrack else {
            return AnyView(
                VStack {
                    Text("Nothing playing")
                        .foregroundColor(.gray)
                    Button("Close") { dismiss() }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.orange)
                }
                .padding()
            )
        }
        return AnyView(
            VStack(spacing: 20) {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                    .padding()
                }

                ArtworkView(url: track.artworkUrl)
                    .frame(width: 260, height: 260)

                VStack(spacing: 6) {
                    Text(track.title)
                        .font(.title2.bold())
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                    Text(track.user.username)
                        .font(.headline)
                        .foregroundColor(.gray)
                    if !track.durationText.isEmpty {
                        Text(track.durationText)
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }

                HStack(spacing: 40) {
                    Button {
                        likes.toggle(track)
                    } label: {
                        Image(systemName: likes.isLiked(track.id) ? "heart.fill" : "heart")
                            .font(.title2)
                            .foregroundColor(likes.isLiked(track.id) ? Theme.orange : .white)
                    }
                    .buttonStyle(.plain)

                    Button {
                        player.togglePlay()
                    } label: {
                        Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 64))
                            .foregroundColor(Theme.orange)
                    }
                    .buttonStyle(.plain)

                    Button {
                        player.next()
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .presentationDetents([.large])
        )
    }
}

/// Slim bar shown above the tab bar while a track is loaded.
struct MiniPlayerBar: View {
    @EnvironmentObject var player: PlayerManager
    @EnvironmentObject var likes: LikeStore
    var onTap: () -> Void

    var body: some View {
        guard let track = player.currentTrack else {
            return AnyView(EmptyView())
        }
        return AnyView(
            Button(action: onTap) {
                HStack(spacing: 10) {
                    ArtworkView(url: track.artworkUrl)
                        .frame(width: 36, height: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Text(track.user.username)
                            .font(.system(size: 11))
                            .foregroundColor(.gray)
                            .lineLimit(1)
                    }
                    Spacer()
                    Button {
                        player.togglePlay()
                    } label: {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .foregroundColor(Theme.orange)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Theme.card)
            }
            .buttonStyle(.plain)
        )
    }
}