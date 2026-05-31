//
//  Track.swift
//  Vinyl
//
// Custom structures to store the data obtained from SpotifyAPI.
//

import SwiftUI

struct LyricLine {
    let time: Double
    let text: String
}

struct Track {
    let title: String
    let artist: String
    let album: String
    let artwork: Image?
    let duration: Double
    var progress: Double
    var isPlaying: Bool
    let lyrics: [LyricLine]
}
