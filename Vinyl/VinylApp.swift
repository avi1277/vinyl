//
//  VinylApp.swift
//  Vinyl
//
//  Created by Avi Patel on 5/27/26.
//

import SwiftUI

@main
struct VinylApp: App {

    @StateObject private var auth = AuthManager.shared

    var body: some Scene {
        Window("Vinyl", id: "main") {
            ContentView()
                .environmentObject(auth)
                .onOpenURL { url in
                    print("OPEN URL:", url)
                    auth.handleCallback(url: url)
                }
        }
        .windowResizability(.contentSize)
    }
}
