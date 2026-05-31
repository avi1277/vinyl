//
//  CurrentLyricView.swift
//  Vinyl
//
//  Created by Avi Patel on 5/30/26.
//

import SwiftUI

struct CurrentLyricView: View {
    let lyrics: [LyricLine]
    let progress: Double

    var currentLine: String {
        lyrics.last(where: { $0.time <= progress + 0.5 })?.text ?? "..."
    }

    var body: some View {
        Text(currentLine)
            .font(.system(size: 26, weight: .semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(.primary)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(radius: 12)
            .frame(width: 320, height: 160)
            .zIndex(10)
            .contentTransition(.opacity)
            .animation(.easeInOut(duration: 0.18), value: currentLine)
    }
}
