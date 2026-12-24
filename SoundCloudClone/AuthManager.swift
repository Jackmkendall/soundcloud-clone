import SwiftUI
import UIKit
import AuthenticationServices

/// Handles SoundCloud OAuth login, keeps the access token, and loads the
/// signed-in user profile. Token survives restarts via UserDefaults.
@MainActor
final class AuthManager: NSObject, ObservableObject {
    @Published var token: String?
    @Published var me: SCUser?
    @Published var isAuthenticating = false
    @Published var errorMessage: String?

    private let tokenKey = "sc_token_v1"
    private let redirectURI = "https://jackmkendall.github.io/soundcloud-clone/callback"

    private var authSession: ASWebAuthenticationSession?

    var isSignedIn: Bool { token != nil }

    override init() {
        super.init()
        token = UserDefaults.standard.string(forKey: tokenKey)
        // Make sure we hold a fresh client id before anything needs it.
        Task { await SoundCloudAPI.refreshClientId() }
        if token != nil {
            Task { await fetchMe() }
        }
    }

    /// Open the SoundCloud authorize page in the system browser.
    func login() {
        let clientId = SoundCloudAPI.currentClientId
        let encodedRedirect =
            redirectURI.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? redirectURI
        guard let url = URL(string: "https://soundcloud.com/connect"
            + "?client_id=\(clientId)"
            + "&redirect_uri=\(encodedRedirect)"
            + "&response_type=code&scope=all") else { return }

        isAuthenticating = true
        let session = ASWebAuthenticationSession(
            url: url,
            callbackURLScheme: "https"
        ) { [weak self] callbackURL, error in
            Task { @MainActor in
                guard let self else { return }
                self.isAuthenticating = false
                if let error {
                    self.errorMessage = "Sign-in failed. \(error.localizedDescription)"
                    return
                }
                guard let callbackURL,
                      let code = Self.code(from: callbackURL) else {
                    self.errorMessage = "Sign-in didn't return a code. Try again."
                    return
                }
                await self.exchangeCode(code)
            }
        }
        session.presentationContextProvider = self
        authSession = session
        session.start()
    }

    /// Pull ?code=… out of the callback URL.
    private static func code(from url: URL) -> String? {
        guard let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        return comps.queryItems?.first(where: { $0.name == "code" })?.value
    }

    /// Swap the authorization code for an access token.
    private func exchangeCode(_ code: String) async {
        guard let url = URL(string: "https://api.soundcloud.com/oauth2/token") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let fields: [(String, String)] = [
            ("client_id", SoundCloudAPI.currentClientId),
            ("redirect_uri", redirectURI),
            ("grant_type", "authorization_code"),
            ("code", code),
        ]
        let body = fields.map { key, value -> String in
            let encoded = value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value
            return "\(key)=\(encoded)"
        }.joined(separator: "&")
        req.httpBody = body.data(using: .utf8)

        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let accessToken = json["access_token"] as? String else {
            errorMessage = "SoundCloud rejected the sign-in. Try again."
            return
        }
        token = accessToken
        UserDefaults.standard.set(accessToken, forKey: tokenKey)
        await fetchMe()
    }

    /// Load the signed-in profile. Failure is non-fatal: we stay signed in
    /// with whatever profile data we have (graceful degradation).
    func fetchMe() async {
        guard let token else { return }
        if let user = try? await SoundCloudAPI.fetchMe(token: token) {
            me = user
        }
    }

    func logout() {
        token = nil
        me = nil
        UserDefaults.standard.removeObject(forKey: tokenKey)
    }
}

extension AuthManager: ASWebAuthenticationPresentationContextProviding {
    nonisolated func presentationContext(for session: ASWebAuthenticationSession) -> UIWindowScene {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive })
            ?? scenes.first else {
            // Login is always tapped from the foreground app, so this is only a
            // theoretical safety net; fail loudly instead of crashing on a nil scene.
            fatalError("AuthManager: no window scene available to present login")
        }
        return scene
    }

    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> UIWindow {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        return scenes.flatMap { $0.windows }.first(where: { $0.isKeyWindow }) ?? UIWindow()
    }
}