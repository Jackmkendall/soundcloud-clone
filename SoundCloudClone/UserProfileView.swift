import SwiftUI

/// A user's profile: avatar, name, and their uploaded tracks.
struct UserProfileView: View {
    let user: SCUser
    @EnvironmentObject var player: PlayerManager
    @State private var tracks: [SCTrack] = []
    @State private var isLoading = true

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Group {
                    if let urlString = user.avatarUrl, let u = URL(string: urlString) {
                        AsyncImage(url: u) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Theme.card
                        }
                    } else {
                        Theme.card
                    }
                }
                .frame(width: 100, height: 100)
                .clipShape(Circle())
                .padding(.top, 20)

                Text(user.username)
                    .font(.title2.bold())
                    .foregroundColor(.white)

                if isLoading {
                    ProgressView()
                } else if tracks.isEmpty {
                    Text("No public tracks.")
                        .foregroundColor(.gray)
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(tracks) { track in
                            TrackRow(track: track) {
                                player.playQueue(tracks, start: track)
                            }
                            .padding(.horizontal)
                        }
                    }
                }
            }
            .padding(.bottom, 30)
        }
        .background(Theme.background)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            isLoading = true
            tracks = (try? await SoundCloudAPI.userTracks(user.id)) ?? []
            isLoading = false
        }
    }
}