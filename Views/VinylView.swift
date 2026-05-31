//
//  VinylView.swift
//  Vinyl
//
//

import SwiftUI

struct VinylView: View {
    let image: Image?
    let isPlaying: Bool

    @State private var rotation: Double = 0

    var body: some View {
        ZStack {

            Circle()
                .fill(Color.black)
                .frame(width: 180, height: 180)
                .shadow(radius: 10)

            Circle()
                .stroke(Color.gray.opacity(0.2), lineWidth: 2)
                .frame(width: 150, height: 150)

            Circle()
                .stroke(Color.gray.opacity(0.15), lineWidth: 2)
                .frame(width: 120, height: 120)

            if let image = image {
                image
                    .resizable()
                    .scaledToFill()
                    .frame(width: 90, height: 90)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 90, height: 90)
            }

            Circle()
                .fill(Color.gray.opacity(0.8))
                .frame(width: 12, height: 12)
        }
        .rotationEffect(.degrees(rotation))
        .onAppear {
            startSpinning()
        }
        .onChange(of: isPlaying) { _, playing in
            if playing {
                startSpinning()
            }
        }
    }

    private func startSpinning() {
        withAnimation(
            .linear(duration: 6)
            .repeatForever(autoreverses: false)
        ) {
            rotation = 360
        }
    }
}
