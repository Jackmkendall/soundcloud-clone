import SwiftUI

/// Library: your liked tracks, persisted across launches.
struct LibraryView: View {
    @EnvironmentObject var likes: LikeStore

    var body: some View {
        NavigationStack {
            Group {
                if likes.liked.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "heart")
                            .font(.largeTitle)
                            .foregroundColor(Theme.textSecondary)
                        Text("No liked tracks yet.")
                            .foregroundColor(Theme.textSecondary)
                        Text("Tap the heart on any track to save it here.")
                            .font(.caption)
                            .foregroundColor(Theme.textSecondary)
                    }
                } else {
                    List {
                        ForEach(likes.liked) { track in
                            TrackRow(track: track)
                                .listRowBackground(Theme.background)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Library")
            .navigationDestination(for: SCTrack.self) { track in
                TrackDetailView(track: track)
            }
            .background(Theme.background)
        }
    }
}