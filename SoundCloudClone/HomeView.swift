import SwiftUI

/// Home feed: genre chips, genre sections of real SoundCloud tracks, pull-to-refresh.
struct HomeView: View {
    static let genres = ["Hip-Hop", "Electronic", "Rock", "Pop", "Jazz", "Classical", "Indie", "Loops"]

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
                            .foregroundColor(Theme.textSecondary)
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
                            // Explore genres row
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(Self.genres, id: \.self) { genre in
                                        NavigationLink(value: genre) {
                                            Text(genre)
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(Theme.textPrimary)
                                                .padding(.vertical, 8)
                                                .padding(.horizontal, 14)
                                                .background(Theme.card)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal)
                            }

                            ForEach(sections, id: \.0) { name, tracks in
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(name)
                                        .font(.title2.bold())
                                        .foregroundColor(Theme.textPrimary)
                                        .padding(.horizontal)
                                    ForEach(tracks) { track in
                                        TrackRow(track: track)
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
            .navigationDestination(for: SCTrack.self) { track in
                TrackDetailView(track: track)
            }
            .navigationDestination(for: String.self) { genre in
                GenreResultsView(genre: genre)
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

/// Results for one genre chip: a track search for the genre name.
struct GenreResultsView: View {
    let genre: String
    @State private var tracks: [SCTrack] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Searching SoundCloud…")
                        .foregroundColor(Theme.textSecondary)
                }
            } else if let errorMessage {
                VStack(spacing: 12) {
                    Text(errorMessage)
                        .foregroundColor(Theme.textSecondary)
                    Button("Retry") { Task { await load() } }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.orange)
                }
            } else if tracks.isEmpty {
                Text("No tracks found for \(genre).")
                    .foregroundColor(Theme.textSecondary)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(tracks) { track in
                            TrackRow(track: track)
                                .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                }
                .refreshable { await load() }
            }
        }
        .navigationTitle(genre)
        .navigationBarTitleDisplayMode(.inline)
        .background(Theme.background)
        .task { await load() }
    }

    private func load() async {
        isLoading = tracks.isEmpty
        errorMessage = nil
        do {
            tracks = try await SoundCloudAPI.searchTracks(genre)
        } catch {
            if tracks.isEmpty {
                errorMessage = "Couldn't load results. Tap Retry."
            }
        }
        isLoading = false
    }
}