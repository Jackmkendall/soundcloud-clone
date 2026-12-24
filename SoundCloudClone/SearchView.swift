import SwiftUI

/// Search for tracks and people, like the real app's Search tab.
struct SearchView: View {
    @State private var query = ""
    @State private var mode: Mode = .tracks
    @State private var tracks: [SCTrack] = []
    @State private var users: [SCUser] = []
    @State private var isSearching = false
    @State private var errorMessage: String?

    enum Mode: String, CaseIterable { case tracks = "Tracks", users = "People" }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Mode", selection: $mode) {
                    ForEach(Mode.allCases, id: \.self) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)
                .padding()

                List {
                    if isSearching {
                        HStack { ProgressView(); Text("Searching…").foregroundColor(Theme.textSecondary) }
                    } else if let errorMessage {
                        Text(errorMessage).foregroundColor(Theme.textSecondary)
                    } else if mode == .tracks {
                        ForEach(tracks) { track in
                            TrackRow(track: track)
                                .listRowBackground(Theme.background)
                        }
                    } else {
                        ForEach(users) { user in
                            NavigationLink(value: user) {
                                UserRow(user: user)
                            }
                            .listRowBackground(Theme.background)
                        }
                    }
                }
                .listStyle(.plain)
                .background(Theme.background)
            }
            .navigationTitle("Search")
            .searchable(text: $query, prompt: "Search SoundCloud")
            .onChange(of: query) { newValue in
                Task { await runSearch() }
            }
            .onChange(of: mode) { _ in
                Task { await runSearch() }
            }
            .navigationDestination(for: SCUser.self) { user in
                UserProfileView(user: user)
            }
            .navigationDestination(for: SCTrack.self) { track in
                TrackDetailView(track: track)
            }
            .background(Theme.background)
        }
    }

    private func runSearch() async {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        errorMessage = nil
        guard q.isEmpty == false else {
            tracks = []
            users = []
            return
        }
        isSearching = true
        do {
            if mode == .tracks {
                tracks = try await SoundCloudAPI.searchTracks(q)
            } else {
                users = try await SoundCloudAPI.searchUsers(q)
            }
        } catch {
            errorMessage = "Search failed. Try again."
        }
        isSearching = false
    }
}

struct UserRow: View {
    let user: SCUser

    var body: some View {
        HStack(spacing: 12) {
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
            .frame(width: 44, height: 44)
            .clipShape(Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(user.username)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.textPrimary)
                Text("SoundCloud user")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.textSecondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }
}