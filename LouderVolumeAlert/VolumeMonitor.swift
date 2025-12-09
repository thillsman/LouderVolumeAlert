//
//  VolumeMonitor.swift
//  LouderVolumeAlert
//
//  Created by Tyler Hillsman on 12/9/25.
//

import Foundation
import CoreAudio
import Combine

class VolumeMonitor: ObservableObject {
    @Published var currentVolume: Float = 0.0
    @Published var isMuted: Bool = false
    @Published var showOverlay: Bool = false

    private var deviceID: AudioDeviceID = 0
    private var volumeListenerAdded = false
    private var muteListenerAdded = false

    init() {
        setupVolumeMonitoring()
        updateCurrentVolume()
        updateMuteState()
    }

    deinit {
        removeVolumeListener()
        removeMuteListener()
    }

    private func setupVolumeMonitoring() {
        deviceID = getDefaultOutputDevice()
        guard deviceID != 0 else { return }

        addVolumeListener()
        addMuteListener()
    }

    private func getDefaultOutputDevice() -> AudioDeviceID {
        var deviceID = AudioDeviceID(0)
        var propertySize = UInt32(MemoryLayout<AudioDeviceID>.size)

        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            0,
            nil,
            &propertySize,
            &deviceID
        )

        if status != noErr {
            print("Failed to get default output device")
            return 0
        }

        return deviceID
    }

    private func addVolumeListener() {
        guard deviceID != 0 else { return }

        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        let status = AudioObjectAddPropertyListener(
            deviceID,
            &propertyAddress,
            volumeChangeListener,
            selfPointer
        )

        if status == noErr {
            volumeListenerAdded = true
        } else {
            print("Failed to add volume listener: \(status)")
        }
    }

    private func removeVolumeListener() {
        guard deviceID != 0 && volumeListenerAdded else { return }

        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        AudioObjectRemovePropertyListener(
            deviceID,
            &propertyAddress,
            volumeChangeListener,
            selfPointer
        )
    }

    private func updateCurrentVolume() {
        guard deviceID != 0 else { return }

        var volume: Float32 = 0.0
        var propertySize = UInt32(MemoryLayout<Float32>.size)

        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = AudioObjectGetPropertyData(
            deviceID,
            &propertyAddress,
            0,
            nil,
            &propertySize,
            &volume
        )

        if status == noErr {
            DispatchQueue.main.async {
                self.currentVolume = volume
            }
        }
    }

    private func addMuteListener() {
        guard deviceID != 0 else { return }

        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        let status = AudioObjectAddPropertyListener(
            deviceID,
            &propertyAddress,
            muteChangeListener,
            selfPointer
        )

        if status == noErr {
            muteListenerAdded = true
        } else {
            print("Failed to add mute listener: \(status)")
        }
    }

    private func removeMuteListener() {
        guard deviceID != 0 && muteListenerAdded else { return }

        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        AudioObjectRemovePropertyListener(
            deviceID,
            &propertyAddress,
            muteChangeListener,
            selfPointer
        )
    }

    private func updateMuteState() {
        guard deviceID != 0 else { return }

        var mute: UInt32 = 0
        var propertySize = UInt32(MemoryLayout<UInt32>.size)

        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = AudioObjectGetPropertyData(
            deviceID,
            &propertyAddress,
            0,
            nil,
            &propertySize,
            &mute
        )

        if status == noErr {
            DispatchQueue.main.async {
                self.isMuted = mute != 0
            }
        }
    }

    fileprivate func handleVolumeChange() {
        updateCurrentVolume()
        updateMuteState()

        DispatchQueue.main.async {
            self.showOverlay = true

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.showOverlay = false
            }
        }
    }

    fileprivate func handleMuteChange() {
        updateMuteState()
        updateCurrentVolume()

        DispatchQueue.main.async {
            self.showOverlay = true

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.showOverlay = false
            }
        }
    }
}

private func volumeChangeListener(
    inObjectID: AudioObjectID,
    inNumberAddresses: UInt32,
    inAddresses: UnsafePointer<AudioObjectPropertyAddress>,
    inClientData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let clientData = inClientData else { return noErr }

    let monitor = Unmanaged<VolumeMonitor>.fromOpaque(clientData).takeUnretainedValue()
    monitor.handleVolumeChange()

    return noErr
}

private func muteChangeListener(
    inObjectID: AudioObjectID,
    inNumberAddresses: UInt32,
    inAddresses: UnsafePointer<AudioObjectPropertyAddress>,
    inClientData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let clientData = inClientData else { return noErr }

    let monitor = Unmanaged<VolumeMonitor>.fromOpaque(clientData).takeUnretainedValue()
    monitor.handleMuteChange()

    return noErr
}
