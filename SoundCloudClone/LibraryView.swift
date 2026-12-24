import SwiftUI

/// Library: your liked tracks, persisted across launches.
struct LibraryView: View {
    @EnvironmentObject var player: PlayerManager
    @EnvironmentObject var likes: LikeStore

    var body: some View {
        NavigationStack {
            Group {
                if likes.liked.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "heart")
                            .font(.largeTitle)
                            .foregroundColor(.gray)
                        Text("No liked tracks yet.")
                            .foregroundColor(.gray)
                        Text("Tap the heart on any track to save it here.")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                } else {
                    List {
                        ForEach(likes.liked) { track in
                            TrackRow(track: track) {
                                player.playQueue(likes.liked, start: track)
                            }
                            .listRowBackground(Theme.background)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Library")
            .background(Theme.background)
        }
    }
}