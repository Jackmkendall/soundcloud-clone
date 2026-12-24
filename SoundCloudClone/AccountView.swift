import SwiftUI

/// Account tab: a login card when signed out; profile header, SoundCloud
/// likes, and a Log Out button when signed in.
struct AccountView: View {
    @EnvironmentObject var auth: AuthManager
    @State private var likes: [SCTrack] = []
    @State private var isLoadingLikes = false
    @State private var likesError: String?

    var body: some View {
        NavigationStack {
            Group {
                if auth.isSignedIn {
                    signedInView
                } else {
                    loginCard
                }
            }
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
            .background(Theme.background)
            .navigationDestination(for: SCTrack.self) { track in
                TrackDetailView(track: track)
            }
        }
        .task { await loadLikes() }
    }

    private var loginCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "waveform")
                .font(.system(size: 56))
                .foregroundColor(Theme.orange)
            Text("SoundCloud")
                .font(.title.bold())
                .foregroundColor(Theme.textPrimary)
            Text("Sign in to see your SoundCloud likes here and keep them synced.")
                .font(.caption)
                .foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)
            Button {
                auth.login()
            } label: {
                Text("Log in with SoundCloud")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 24)
                    .background(Theme.orange)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(auth.isAuthenticating)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var signedInView: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 12) {
                    Group {
                        if let urlString = auth.me?.avatarUrl, let u = URL(string: urlString) {
                            AsyncImage(url: u) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Theme.card
                            }
                        } else {
                            Theme.card
                        }
                    }
                    .frame(width: 60, height: 60)
                    .clipShape(Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(auth.me?.username ?? "You")
                            .font(.headline)
                            .foregroundColor(Theme.textPrimary)
                        Text("Signed in to SoundCloud")
                            .font(.caption)
                            .foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                }
                .padding(.horizontal)

                Text("Your SoundCloud likes")
                    .font(.title2.bold())
                    .foregroundColor(Theme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                if isLoadingLikes {
                    ProgressView()
                } else if let likesError {
                    Text(likesError)
                        .foregroundColor(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                } else if likes.isEmpty {
                    Text("No SoundCloud likes yet — tap the heart on any track.")
                        .foregroundColor(Theme.textSecondary)
                        .padding(.horizontal)
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(likes) { track in
                            TrackRow(track: track)
                                .padding(.horizontal)
                        }
                    }
                }

                Button("Log Out") {
                    auth.logout()
                    likes = []
                    likesError = nil
                }
                .buttonStyle(.bordered)
                .tint(Theme.orange)
                .padding(.top, 10)
            }
            .padding(.vertical)
        }
        .refreshable { await loadLikes() }
    }

    private func loadLikes() async {
        guard auth.isSignedIn, let token = auth.token else {
            likes = []
            return
        }
        guard let userId = auth.me?.id else {
            // Signed in, but the profile fetch failed — stay degraded gracefully.
            likes = []
            likesError = "Signed in, but your profile couldn't be loaded. Sign out and back in to retry."
            return
        }
        isLoadingLikes = true
        likesError = nil
        do {
            likes = try await SoundCloudAPI.fetchUserLikes(userId: userId, token: token)
        } catch {
            likesError = "Couldn't load your SoundCloud likes. Pull down to retry."
        }
        isLoadingLikes = false
    }
}