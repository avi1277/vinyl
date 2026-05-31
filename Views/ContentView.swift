//
//  ContentView.swift
//  Vinyl
//
// Main mini-player UI combining album artwork, metadata, controls, and synced lyrics that update in real time.
//
//

import SwiftUI

struct ContentView: View {

    @StateObject private var nowPlaying = NowPlayingService()
    @EnvironmentObject var auth: AuthManager

    var body: some View {

        let track = nowPlaying.currentTrack

        HStack(alignment: .center, spacing: 10) {

            VStack(spacing: 5) {

                if auth.accessToken == nil {
                    Button("Login to Spotify") {
                        auth.login()
                    }
                }

                VinylView(
                    image: track?.artwork,
                    isPlaying: track?.isPlaying ?? false
                )
                .frame(width: 180, height: 180)

                Text(track?.title ?? "-")
                    .font(.system(size: 18, weight: .semibold, design: .default))
                    .tracking(-0.2)
                    .lineLimit(1)

                Text(track?.artist ?? "-")
                    .font(.system(size: 14, weight: .medium, design: .default))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(track?.album ?? "-")
                    .font(.system(size: 12, weight: .regular, design: .default))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)

                PlaybackControls( nowPlaying: nowPlaying,
                                  isPlaying: track?.isPlaying ?? false)
            }

            VStack {
                Spacer()

                CurrentLyricView(
                    lyrics: track?.lyrics ?? [],
                    progress: track?.progress ?? 0
                )
                .padding()

                Spacer()
            }
            .frame(width: 240)
        }
        .padding(.horizontal, 12)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 30))
        .background(WindowAccessor())
    }
}

#Preview {
    ContentView()
}
