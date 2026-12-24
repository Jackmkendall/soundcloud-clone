import SwiftUI

enum Theme {
    /// SoundCloud brand orange.
    static let orange = Color(red: 1.0, green: 0.33, blue: 0.0)
    static let background = Color(red: 0.09, green: 0.09, blue: 0.11)
    static let card = Color(red: 0.15, green: 0.15, blue: 0.18)
}

/// A tappable track row: artwork, title, user, duration, like button.
/// Tapping the row opens the track's detail page.
struct TrackRow: View {
    let track: SCTrack
    @EnvironmentObject var likes: LikeStore
    @EnvironmentObject var player: PlayerManager

    var body: some View {
        NavigationLink(value: track) {
            HStack(spacing: 12) {
                ArtworkView(url: track.artworkUrl)
                    .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text(track.user.username)
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                        .lineLimit(1)
                    if !track.durationText.isEmpty {
                        Text(track.durationText)
                            .font(.system(size: 11))
                            .foregroundColor(.gray)
                    }
                }
                Spacer()
                Button {
                    likes.toggle(track)
                } label: {
                    Image(systemName: likes.isLiked(track.id) ? "heart.fill" : "heart")
                        .foregroundColor(likes.isLiked(track.id) ? Theme.orange : .gray)
                }
                .buttonStyle(.plain)
                if player.currentTrack?.id == track.id {
                    Image(systemName: "waveform")
                        .foregroundColor(Theme.orange)
                }
            }
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }
}

/// Rounded artwork with a graceful placeholder.
struct ArtworkView: View {
    let url: String?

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
        .frame(width: 52, height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}