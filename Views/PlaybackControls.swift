//
//  PlaybackControls.swift
//  Vinyl
//

import SwiftUI

struct PlaybackControls: View {
    
    let nowPlaying: NowPlayingService
    let isPlaying: Bool

    var body: some View {
        HStack(spacing: 24) {
            
            Button(action: {
                nowPlaying.previousTrack()
            }) {
                Image(systemName: "backward.fill")
                    .font(.title2)
            }

            Button(action: {
                nowPlaying.togglePlayback(isPlaying: isPlaying)
            }) {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.title)
            }

            Button(action: {
                nowPlaying.nextTrack()
            }) {
                Image(systemName: "forward.fill")
                    .font(.title2)
            }
        }
        .buttonStyle(.plain)
    }
}
