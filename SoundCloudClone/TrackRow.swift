import SwiftUI

/// SoundCloud's real look: light surfaces, dark text, brand-orange accents.
enum Theme {
    /// SoundCloud brand orange (#FF5500).
    static let orange = Color(red: 1.0, green: 0.33, blue: 0.0)
    static let background = Color.white
    static let card = Color(red: 0.93, green: 0.94, blue: 0.96)
    static let textPrimary = Color(red: 0.10, green: 0.11, blue: 0.14)
    static let textSecondary = Color(red: 0.45, green: 0.47, blue: 0.52)
}

/// A tappable track row: artwork, title, user, duration, like button.
/// Tapping the row opens the track's detail page.
struct TrackRow: View {
    let track: SCTrack
    @EnvironmentObject var likes: LikeStore
    @EnvironmentObject var player: PlayerManager
    @EnvironmentObject var auth: AuthManager

    var body: some View {
        NavigationLink(value: track) {
            HStack(spacing: 12) {
                ArtworkView(url: track.artworkUrl, size: 60)
                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.textPrimary)
                        .lineLimit(1)
                    Text(track.user.username)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.textSecondary)
                        .lineLimit(1)
                    if !track.durationText.isEmpty {
                        Text(track.durationText)
                            .font(.system(size: 11))
                            .foregroundColor(Theme.textSecondary)
                    }
                }
                Spacer()
                if player.currentTrack?.id == track.id {
                    Image(systemName: "waveform")
                        .foregroundColor(Theme.orange)
                }
                Button {
                    likes.toggle(track)
                    // Match the real app: sync the like to SoundCloud when signed in.
                    guard let token = auth.token else { return }
                    let nowLiked = likes.isLiked(track.id)
                    Task { _ = await SoundCloudAPI.setTrackLiked(trackId: track.id, liked: nowLiked, token: token) }
                } label: {
                    Image(systemName: likes.isLiked(track.id) ? "heart.fill" : "heart")
                        .foregroundColor(likes.isLiked(track.id) ? Theme.orange : Theme.textSecondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}

/// Rounded artwork with a graceful placeholder. The caller controls the size,
/// so big player screens no longer get a tiny fixed image inside a large frame.
struct ArtworkView: View {
    let url: String?
    var size: CGFloat = 52

    var body: some View {
        Group {
            if let urlString = url, let u = URL(string: urlString) {
                AsyncImage(url: u) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Theme.card
                }
            } else {
                Theme.card
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}