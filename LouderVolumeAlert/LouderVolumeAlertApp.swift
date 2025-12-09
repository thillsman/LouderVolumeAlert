//
//  LouderVolumeAlertApp.swift
//  LouderVolumeAlert
//
//  Created by Tyler Hillsman on 12/9/25.
//

import SwiftUI
import AppKit

@main
struct LouderVolumeAlertApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var volumeMonitor: VolumeMonitor!
    var overlayWindow: OverlayWindow?
    var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        volumeMonitor = VolumeMonitor()

        setupStatusBarItem()
        setupOverlayWindow()
        observeVolumeChanges()
    }

    private func setupStatusBarItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "speaker.wave.2.fill", accessibilityDescription: "Volume Alert")
            button.target = self
            button.action = #selector(statusBarButtonClicked)
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "About LouderVolumeAlert", action: #selector(showAbout), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        statusItem?.menu = menu
    }

    @objc private func statusBarButtonClicked() {
    }

    @objc private func showAbout() {
        let alert = NSAlert()
        alert.messageText = "LouderVolumeAlert"
        alert.informativeText = "Shows a fullscreen overlay when you change the system volume."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    private func setupOverlayWindow() {
        overlayWindow = OverlayWindow()
        overlayWindow?.contentView = NSHostingView(rootView: Color.clear)
        overlayWindow?.orderOut(nil)
    }

    private func observeVolumeChanges() {
        volumeMonitor.$showOverlay
            .sink { [weak self] shouldShow in
                if shouldShow {
                    self?.showOverlay()
                } else {
                    self?.hideOverlay()
                }
            }
            .store(in: &cancellables)
    }

    private var cancellables = Set<AnyCancellable>()

    private func showOverlay() {
        guard let window = overlayWindow else { return }

        let overlayView = OverlayView(volume: volumeMonitor.currentVolume, isMuted: volumeMonitor.isMuted)
        window.contentView = NSHostingView(rootView: overlayView)

        window.setFrame(NSScreen.main?.frame ?? .zero, display: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func hideOverlay() {
        overlayWindow?.orderOut(nil)
    }
}

import Combine
