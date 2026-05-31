//
//  NowPlayingService.swift
//  Vinyl
//
//  Handles real-time Spotify playback syncing. Includes polling Spotify for current track state,
//  smooth local progress interpolation, artwork and lyrics caching, and playback control.
//

import Foundation
import Combine
import SwiftUI
import AppKit

final class NowPlayingService: ObservableObject {

    @Published var currentTrack: Track?

    private var timer: AnyCancellable?
    private var lyricTimer: AnyCancellable?

    private var lastTrackID: String?
    private var cachedArtwork: Image?
    private var cachedLyrics: [LyricLine] = []

    private var lastSpotifyProgress: Double = 0
    private var lastSyncTime = Date()
    private var cancellables: Set<AnyCancellable> = []
    private var isFetching = false

    init() {
        AuthManager.shared.$accessToken
            .sink { [weak self] token in
                if token != nil {
                    self?.startPolling()
                } else {
                    self?.timer?.cancel()
                    self?.lyricTimer?.cancel()
                }
            }
            .store(in: &cancellables)
    }

    private func startPolling() {
        timer?.cancel()
        timer = Timer.publish(every: 5, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.fetchNowPlaying()
            }

        lyricTimer?.cancel()
        lyricTimer = Timer.publish(every: 0.1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tickProgress()
            }
    }

    private func stopPollingFor(_ seconds: Double) {
        timer?.cancel()
        lyricTimer?.cancel()
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
            self.startPolling()
        }
    }

    private func tickProgress() {
        guard var track = currentTrack, track.isPlaying else { return }
        track.progress = estimatedProgress(isPlaying: true)
        currentTrack = track
    }

    func fetchNowPlaying() {
        guard !isFetching else { return }
        isFetching = true

        guard let token = AuthManager.shared.accessToken else {
            isFetching = false
            DispatchQueue.main.async { self.currentTrack = nil }
            return
        }

        let url = URL(string: "https://api.spotify.com/v1/me/player/currently-playing")!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        URLSession.shared.dataTask(with: request) { data, response, error in

            defer { self.isFetching = false }

            guard error == nil,
                  let http = response as? HTTPURLResponse else { return }

            if http.statusCode == 429 {
                let retryAfter = Double(http.value(forHTTPHeaderField: "Retry-After") ?? "30") ?? 30
                DispatchQueue.main.async { self.stopPollingFor(retryAfter) }
                return
            }

            if http.statusCode == 204 {
                DispatchQueue.main.async { self.currentTrack = nil }
                return
            }

            guard
                let data = data,
                let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                let item = json["item"] as? [String: Any],
                let trackID = item["id"] as? String,
                let name = item["name"] as? String,
                let artists = item["artists"] as? [[String: Any]],
                let artist = artists.first?["name"] as? String,
                let albumData = item["album"] as? [String: Any],
                let album = albumData["name"] as? String,
                let images = albumData["images"] as? [[String: Any]],
                let artworkURL = images.first?["url"] as? String,
                let isPlaying = json["is_playing"] as? Bool
            else { return }

            let spotifyProgress = (json["progress_ms"] as? Double ?? 0) / 1000
            self.lastSpotifyProgress = spotifyProgress
            self.lastSyncTime = Date()

            let smoothProgress = self.estimatedProgress(isPlaying: isPlaying)

            if self.lastTrackID != trackID {
                self.lastTrackID = trackID

                self.loadImage(from: artworkURL) { image in
                    self.cachedArtwork = image

                    self.fetchLyrics(title: name, artist: artist) { lyrics in
                        self.cachedLyrics = lyrics
                        self.publishTrack(title: name, artist: artist, album: album,
                                          progress: smoothProgress, isPlaying: isPlaying)
                    }
                }
            } else {
                self.publishTrack(title: name, artist: artist, album: album,
                                  progress: smoothProgress, isPlaying: isPlaying)
            }

        }.resume()
    }

    private func estimatedProgress(isPlaying: Bool) -> Double {
        guard isPlaying else { return lastSpotifyProgress }
        return lastSpotifyProgress + Date().timeIntervalSince(lastSyncTime)
    }

    private func publishTrack(title: String, artist: String, album: String,
                               progress: Double, isPlaying: Bool) {
        DispatchQueue.main.async {
            self.currentTrack = Track(
                title: title,
                artist: artist,
                album: album,
                artwork: self.cachedArtwork,
                duration: 0,
                progress: progress,
                isPlaying: isPlaying,
                lyrics: self.cachedLyrics
            )
        }
    }

    func loadImage(from urlString: String, completion: @escaping (Image?) -> Void) {
        guard let url = URL(string: urlString) else { completion(nil); return }

        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data = data, let nsImage = NSImage(data: data) else {
                DispatchQueue.main.async { completion(nil) }
                return
            }
            DispatchQueue.main.async { completion(Image(nsImage: nsImage)) }
        }.resume()
    }

    func parseSyncedLyrics(_ raw: String) -> [LyricLine] {
        raw.components(separatedBy: "\n").compactMap { line in
            guard let closeBracket = line.firstIndex(of: "]"),
                  line.hasPrefix("[") else { return nil }

            let timeString = String(line[line.index(after: line.startIndex)..<closeBracket])
            let lyricText = String(line[line.index(after: closeBracket)...])
            let parts = timeString.split(separator: ":")

            guard parts.count == 2,
                  let minutes = Double(parts[0]),
                  let seconds = Double(parts[1]) else { return nil }

            return LyricLine(time: minutes * 60 + seconds, text: lyricText)
        }
    }

    func fetchLyrics(title: String, artist: String, completion: @escaping ([LyricLine]) -> Void) {
        let queryTitle = title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let queryArtist = artist.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let urlString = "https://lrclib.net/api/get?track_name=\(queryTitle)&artist_name=\(queryArtist)"

        guard let url = URL(string: urlString) else { completion([]); return }

        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let synced = json["syncedLyrics"] as? String
            else {
                DispatchQueue.main.async { completion([]) }
                return
            }
            let parsed = self.parseSyncedLyrics(synced)
            DispatchQueue.main.async { completion(parsed) }
        }.resume()
    }

    private func sendPlaybackCommand(endpoint: String, method: String = "POST") {
        guard let token = AuthManager.shared.accessToken else { return }

        let url = URL(string: "https://api.spotify.com/v1/me/player/\(endpoint)")!
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        URLSession.shared.dataTask(with: request) { _, _, _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                guard !self.isFetching else { return }
                self.fetchNowPlaying()
            }
        }.resume()
    }

    func togglePlayback(isPlaying: Bool) {
        sendPlaybackCommand(endpoint: isPlaying ? "pause" : "play", method: "PUT")
    }

    func nextTrack() { sendPlaybackCommand(endpoint: "next") }
    func previousTrack() { sendPlaybackCommand(endpoint: "previous") }
}
