//
//  OverlayWindow.swift
//  LouderVolumeAlert
//
//  Created by Tyler Hillsman on 12/9/25.
//

import SwiftUI
import AppKit

class OverlayWindow: NSWindow {
    init() {
        super.init(
            contentRect: NSScreen.main?.frame ?? .zero,
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        self.level = .statusBar
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = false
        self.ignoresMouseEvents = true
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }
}

struct OverlayView: View {
    let volume: Float
    let isMuted: Bool

    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: volumeIcon)
                    .font(.system(size: 120))
                    .foregroundColor(isMuted ? .red : .white)

                if isMuted {
                    Text("MUTED")
                        .font(.system(size: 80, weight: .bold))
                        .foregroundColor(.red)
                } else {
                    Text("\(Int(volume * 100))%")
                        .font(.system(size: 80, weight: .bold))
                        .foregroundColor(.white)
                }

                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.white.opacity(0.3))
                            .frame(height: 20)

                        RoundedRectangle(cornerRadius: 10)
                            .fill(isMuted ? Color.red : Color.white)
                            .frame(width: isMuted ? 0 : geometry.size.width * CGFloat(volume), height: 20)
                    }
                }
                .frame(height: 20)
                .padding(.horizontal, 100)
            }
            .frame(maxWidth: 600)
        }
    }

    private var volumeIcon: String {
        if isMuted {
            return "speaker.slash.fill"
        } else if volume == 0 {
            return "speaker.fill"
        } else if volume < 0.33 {
            return "speaker.wave.1.fill"
        } else if volume < 0.66 {
            return "speaker.wave.2.fill"
        } else {
            return "speaker.wave.3.fill"
        }
    }
}
