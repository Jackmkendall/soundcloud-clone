import SwiftUI

/// Full-screen player: artwork, title, user, a real seek bar with times,
/// and previous / like / play-pause / next controls — laid out like
/// SoundCloud's actual now-playing screen.
struct NowPlayingView: View {
    @EnvironmentObject var player: PlayerManager
    @EnvironmentObject var likes: LikeStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        guard let track = player.currentTrack else {
            return AnyView(
                VStack(spacing: 14) {
                    Text("Nothing playing")
                        .foregroundColor(Theme.textSecondary)
                    Button("Close") { dismiss() }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.orange)
                }
                .padding()
            )
        }
        let duration = max(player.duration, 1)
        return AnyView(
            VStack(spacing: 18) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.title2)
                            .foregroundColor(Theme.textPrimary)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }

                ArtworkView(url: track.artworkUrl, size: 260)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(spacing: 6) {
                    Text(track.title)
                        .font(.title2.bold())
                        .foregroundColor(Theme.textPrimary)
                        .multilineTextAlignment(.center)
                    Text(track.user.username)
                        .font(.headline)
                        .foregroundColor(Theme.textSecondary)
                }

                // Seek bar with elapsed / total time, like the real app.
                VStack(spacing: 4) {
                    Slider(
                        value: Binding(
                            get: { player.currentTime },
                            set: { player.seek(to: $0) }
                        ),
                        in: 0...duration
                    )
                    .tint(Theme.orange)
                    HStack {
                        Text(Self.format(player.currentTime))
                            .font(.system(size: 11))
                            .foregroundColor(Theme.textSecondary)
                        Spacer()
                        Text(Self.format(duration))
                            .font(.system(size: 11))
                            .foregroundColor(Theme.textSecondary)
                    }
                }
                .padding(.horizontal)

                HStack(spacing: 36) {
                    Button {
                        player.previous()
                    } label: {
                        Image(systemName: "backward.fill")
                            .font(.title2)
                            .foregroundColor(Theme.textPrimary)
                    }
                    .buttonStyle(.plain)

                    Button {
                        likes.toggle(track)
                    } label: {
                        Image(systemName: likes.isLiked(track.id) ? "heart.fill" : "heart")
                            .font(.title2)
                            .foregroundColor(likes.isLiked(track.id) ? Theme.orange : Theme.textPrimary)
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
                            .foregroundColor(Theme.textPrimary)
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

    private static func format(_ seconds: Double) -> String {
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

/// Slim bar shown above the tab bar while a track is loaded.
struct MiniPlayerBar: View {
    @EnvironmentObject var player: PlayerManager
    var onTap: () -> Void

    var body: some View {
        guard let track = player.currentTrack else {
            return AnyView(EmptyView())
        }
        return AnyView(
            HStack(spacing: 10) {
                Button(action: onTap) {
                    HStack(spacing: 10) {
                        ArtworkView(url: track.artworkUrl, size: 36)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(track.title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Theme.textPrimary)
                                .lineLimit(1)
                            Text(track.user.username)
                                .font(.system(size: 11))
                                .foregroundColor(Theme.textSecondary)
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
                Button {
                    player.togglePlay()
                } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.title3)
                        .foregroundColor(Theme.orange)
                }
                .buttonStyle(.plain)
                Button {
                    player.next()
                } label: {
                    Image(systemName: "forward.fill")
                        .foregroundColor(Theme.textSecondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Theme.card)
        )
    }
}