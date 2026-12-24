import SwiftUI

/// Home feed: genre sections of real SoundCloud tracks, pull-to-refresh.
struct HomeView: View {
    @EnvironmentObject var player: PlayerManager
    @State private var sections: [(String, [SCTrack])] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Loading SoundCloud…")
                            .foregroundColor(.gray)
                    }
                } else if let errorMessage {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                        Text(errorMessage)
                            .multilineTextAlignment(.center)
                        Button("Retry") { Task { await load() } }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.orange)
                    }
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 20) {
                            ForEach(sections, id: \.0) { name, tracks in
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(name)
                                        .font(.title2.bold())
                                        .foregroundColor(.white)
                                        .padding(.horizontal)
                                    ForEach(tracks) { track in
                                        TrackRow(track: track) {
                                            player.playQueue(tracks, start: track)
                                        }
                                        .padding(.horizontal)
                                    }
                                }
                            }
                        }
                        .padding(.vertical)
                    }
                    .refreshable { await load() }
                    .background(Theme.background)
                }
            }
            .navigationTitle("SoundCloud")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await load() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .background(Theme.background)
        }
        .task { await load() }
    }

    private func load() async {
        isLoading = sections.isEmpty
        errorMessage = nil
        do {
            sections = try await SoundCloudAPI.homeFeed()
        } catch {
            if sections.isEmpty {
                errorMessage = "Couldn't reach SoundCloud. Check your connection and tap Retry."
            }
        }
        isLoading = false
    }
}