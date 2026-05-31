//
//  AuthManager.swift
//  Vinyl
//
//  Handles Spotify authorization via PKCE. Requires Spotify Premium.
//

import Foundation
import AppKit
import Combine
import CryptoKit

final class AuthManager: ObservableObject {

    static let shared = AuthManager()

    @Published var accessToken: String?

    private let clientID: String = {
        guard let id = Bundle.main.object(forInfoDictionaryKey: "SPOTIFY_CLIENT_ID") as? String else {
            fatalError("Missing SPOTIFY_CLIENT_ID")
        }
        return id
    }()

    private let redirectURI = "vinyl://callback"
    private let verifierKey = "pkce.code_verifier"


    func login() {
        let verifier = Self.generateCodeVerifier()
        let challenge = Self.generateCodeChallenge(from: verifier)

        UserDefaults.standard.set(verifier, forKey: verifierKey)

        let scope = [
            "user-read-currently-playing",
            "user-read-playback-state",
            "user-modify-playback-state"
        ].joined(separator: " ")

        var components = URLComponents(string: "https://accounts.spotify.com/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "scope", value: scope),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: challenge)
        ]

        guard let url = components.url else { return }
        NSWorkspace.shared.open(url)
    }

    func handleCallback(url: URL) {
        guard
            let components = URLComponents(url: url, resolvingAgainstBaseURL: true),
            let code = components.queryItems?.first(where: { $0.name == "code" })?.value,
            let verifier = UserDefaults.standard.string(forKey: verifierKey)
        else { return }

        exchangeCodeForToken(code: code, verifier: verifier)
    }

    private func exchangeCodeForToken(code: String, verifier: String) {
        let url = URL(string: "https://accounts.spotify.com/api/token")!

        var request = URLRequest(url: url)
        request.httpMethod = "POST"

        let bodyParams = [
            "client_id": clientID,
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": redirectURI,
            "code_verifier": verifier
        ]

        request.httpBody = bodyParams
            .map { "\($0.key)=\($0.value)" }
            .joined(separator: "&")
            .data(using: .utf8)

        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        URLSession.shared.dataTask(with: request) { data, _, error in
            guard error == nil,
                  let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let token = json["access_token"] as? String
            else { return }

            DispatchQueue.main.async {
                self.accessToken = token
            }

            UserDefaults.standard.removeObject(forKey: self.verifierKey)
        }.resume()
    }

    private static func generateCodeVerifier() -> String {
        let chars = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        return String((0..<128).compactMap { _ in chars.randomElement() })
    }

    private static func generateCodeChallenge(from verifier: String) -> String {
        let data = Data(verifier.utf8)
        let hash = SHA256.hash(data: data)
        return Data(hash)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
