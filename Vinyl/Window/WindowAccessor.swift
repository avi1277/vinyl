//
//  WindowAccessor.swift
//  Vinyl
//
// Alters Apple default window to create a window with no titlebar that floats, meaning stays on top of all windows at all times.
//  Created by Avi Patel on 5/30/26.
//

import SwiftUI
import AppKit

struct WindowAccessor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()

        DispatchQueue.main.async {
            if let window = view.window {
                window.level = .floating
                window.collectionBehavior = [
                                 .canJoinAllSpaces,
                                 .fullScreenAuxiliary
                             ]
                window.titleVisibility = .hidden
                window.titlebarAppearsTransparent = true
                window.styleMask.remove(.titled)
                window.styleMask.remove(.resizable)
                window.isMovableByWindowBackground = true
                window.backgroundColor = .clear
                window.isOpaque = false
            }
        }

        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
