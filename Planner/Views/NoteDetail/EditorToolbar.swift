//
//  EditorToolbar.swift
//  Planner
//
//  Created by Claude on 21/03/26.
//

import SwiftUI
import PhotosUI
import AVFoundation
import UIKit

/// Toolbar that appears above the keyboard with formatting and media options
struct EditorToolbar: View {
    var onAddPhoto: () -> Void
    var onAddVideo: () -> Void
    var onAddVoiceNote: () -> Void
    var onDismissKeyboard: () -> Void
    var onBold: (() -> Void)?
    var onItalic: (() -> Void)?
    var onUnderline: (() -> Void)?
    var onBulletList: (() -> Void)?

    // Formatting state
    var isBoldActive: Bool = false
    var isItalicActive: Bool = false
    var isUnderlineActive: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            // Formatting buttons
            if onBold != nil {
                FormatButton(
                    icon: "bold",
                    isActive: isBoldActive,
                    action: { onBold?() }
                )

                FormatButton(
                    icon: "italic",
                    isActive: isItalicActive,
                    action: { onItalic?() }
                )

                FormatButton(
                    icon: "underline",
                    isActive: isUnderlineActive,
                    action: { onUnderline?() }
                )

                FormatButton(
                    icon: "list.bullet",
                    isActive: false,
                    action: { onBulletList?() }
                )

                Divider()
                    .frame(height: 24)
                    .padding(.horizontal, 4)
            }

            // Photo button
            Button(action: onAddPhoto) {
                Image(systemName: "photo")
                    .font(.title3)
                    .foregroundColor(.primary)
            }
            .accessibilityLabel("Add Photo")

            // Video button
            Button(action: onAddVideo) {
                Image(systemName: "video")
                    .font(.title3)
                    .foregroundColor(.primary)
            }
            .accessibilityLabel("Add Video")

            // Voice note button
            Button(action: onAddVoiceNote) {
                Image(systemName: "mic")
                    .font(.title3)
                    .foregroundColor(.primary)
            }
            .accessibilityLabel("Record Voice Note")

            Spacer()

            // Dismiss keyboard button
            Button(action: onDismissKeyboard) {
                Image(systemName: "keyboard.chevron.compact.down")
                    .font(.title3)
                    .foregroundColor(.secondary)
            }
            .accessibilityLabel("Dismiss Keyboard")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Format Button
struct FormatButton: View {
    let icon: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(isActive ? .title3.bold() : .title3)
                .foregroundColor(isActive ? .blue : .primary)
                .frame(width: 32, height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isActive ? Color.blue.opacity(0.15) : Color.clear)
                )
        }
    }
}

// MARK: - Voice Recording Sheet
struct VoiceRecordingSheet: View {
    @StateObject private var recorder = VoiceRecorder()
    @State private var recordedData: Data?
    @State private var recordedDuration: Double = 0
    @State private var isReviewing = false
    @State private var isPlayingPreview = false
    @State private var previewPlayer: AVAudioPlayer?
    @State private var liveWaveformLevels: [Float] = Array(repeating: 0.1, count: 40)
    @State private var previewWaveformSamples: [Float] = []
    @State private var previewProgress: Double = 0
    @State private var previewTimer: Timer?

    var onComplete: (Data, Double) -> Void
    var onCancel: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                Button("Cancel") {
                    cleanup()
                    onCancel()
                }
                .frame(width: 60, alignment: .leading)

                Spacer()

                Text(isReviewing ? "Review" : "Voice Note")
                    .font(.headline)

                Spacer()

                Button("Save") {
                    if let data = recordedData {
                        onComplete(data, recordedDuration)
                    }
                }
                .fontWeight(.semibold)
                .foregroundColor(isReviewing ? .accentColor : .gray)
                .disabled(!isReviewing)
                .frame(width: 60, alignment: .trailing)
            }
            .padding(.horizontal)
            .padding(.top, 20)

            if isReviewing {
                // Review mode - playback UI
                reviewView
            } else {
                // Recording mode
                recordingView
            }
        }
        .gesture(
            DragGesture()
                .onEnded { value in
                    if value.translation.height > 100 && !isReviewing {
                        recorder.cancelRecording()
                        onCancel()
                    }
                }
        )
        .onDisappear {
            cleanup()
        }
    }

    // MARK: - Recording View
    private var recordingView: some View {
        VStack(spacing: 24) {
            Spacer()

            // Mic icon with pulse
            ZStack {
                // Pulsing circles
                if recorder.isRecording {
                    Circle()
                        .fill(Color.red.opacity(0.1))
                        .scaleEffect(1.5 + CGFloat(recorder.audioLevel * 0.5))
                        .animation(.easeInOut(duration: 0.1), value: recorder.audioLevel)

                    Circle()
                        .fill(Color.red.opacity(0.2))
                        .scaleEffect(1.2 + CGFloat(recorder.audioLevel * 0.3))
                        .animation(.easeInOut(duration: 0.1), value: recorder.audioLevel)
                }

                Circle()
                    .fill(recorder.isRecording ? Color.red : Color.secondary.opacity(0.3))
                    .frame(width: 80, height: 80)

                Image(systemName: "mic.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.white)
            }
            .frame(width: 160, height: 160)

            // Live waveform
            if recorder.isRecording {
                LiveWaveformView(
                    levels: liveWaveformLevels,
                    color: .red,
                    barWidth: 4,
                    barSpacing: 3
                )
                .frame(height: 60)
                .padding(.horizontal, 40)
                .onChange(of: recorder.audioLevel) { _, newLevel in
                    updateLiveWaveform(with: newLevel)
                }
            } else {
                // Placeholder when not recording
                HStack(spacing: 3) {
                    ForEach(0..<40, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.secondary.opacity(0.2))
                            .frame(width: 4, height: 8)
                    }
                }
                .frame(height: 60)
                .padding(.horizontal, 40)
            }

            // Duration
            Text(recorder.formattedDuration)
                .font(.system(size: 48, weight: .light, design: .monospaced))
                .foregroundColor(.primary)

            Text("Max: \(recorder.formattedMaxDuration)")
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()

            // Record/Stop button
            if recorder.isRecording {
                Button(action: stopAndReview) {
                    ZStack {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 70, height: 70)

                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white)
                            .frame(width: 24, height: 24)
                    }
                }
            } else {
                Button(action: {
                    Task {
                        try? await recorder.startRecording()
                    }
                }) {
                    ZStack {
                        Circle()
                            .stroke(Color.red, lineWidth: 4)
                            .frame(width: 70, height: 70)

                        Circle()
                            .fill(Color.red)
                            .frame(width: 54, height: 54)
                    }
                }
            }

            // Hint text
            Text(recorder.isRecording ? "Tap to stop" : "Tap to record")
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()
                .frame(height: 40)
        }
    }

    private func updateLiveWaveform(with level: Float) {
        // Shift existing levels left and add new level at the end
        liveWaveformLevels.removeFirst()
        liveWaveformLevels.append(max(0.1, level))
    }

    // MARK: - Review View
    private var reviewView: some View {
        VStack(spacing: 24) {
            Spacer()

            // Play button
            Button(action: togglePreviewPlayback) {
                ZStack {
                    Circle()
                        .fill(isPlayingPreview ? Color.green : Color.secondary.opacity(0.15))
                        .frame(width: 64, height: 64)

                    Image(systemName: isPlayingPreview ? "pause.fill" : "play.fill")
                        .font(.title2)
                        .foregroundColor(isPlayingPreview ? .white : .primary)
                }
            }

            // Waveform with progress
            if previewWaveformSamples.isEmpty {
                WaveformPlaceholder()
                    .frame(height: 60)
                    .padding(.horizontal, 40)
            } else {
                AudioWaveformView(
                    samples: previewWaveformSamples,
                    progress: previewProgress,
                    isPlaying: isPlayingPreview,
                    activeColor: .green,
                    inactiveColor: Color.secondary.opacity(0.25),
                    barWidth: 4,
                    barSpacing: 3
                )
                .frame(height: 60)
                .padding(.horizontal, 40)
            }

            // Duration
            HStack {
                Text(formatDuration(recordedDuration * previewProgress))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .monospacedDigit()

                Spacer()

                Text(formatDuration(recordedDuration))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 40)

            // Main duration display
            Text(formatDuration(recordedDuration))
                .font(.system(size: 48, weight: .light, design: .monospaced))
                .foregroundColor(.primary)

            Text("Tap play to preview")
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()

            // Re-record button
            Button(action: reRecord) {
                HStack {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Re-record")
                }
                .foregroundColor(.red)
            }

            Spacer()
                .frame(height: 40)
        }
    }

    // MARK: - Actions

    private func stopAndReview() {
        // Capture duration before stopping (stopRecording may clear it)
        let currentDuration = recorder.duration

        if let data = recorder.stopRecording() {
            recordedData = data
            recordedDuration = currentDuration > 0 ? currentDuration : 1.0
            isReviewing = true

            // Load waveform for preview
            Task {
                let samples = await AudioAnalyzer.extractSamples(from: data, sampleCount: 50)
                await MainActor.run {
                    previewWaveformSamples = samples
                }
            }
        } else {
            // If stopRecording returns nil, still try to transition to review
            // This handles edge cases
            print("Warning: stopRecording returned nil")
        }
    }

    private func togglePreviewPlayback() {
        guard let data = recordedData else { return }

        if isPlayingPreview {
            previewPlayer?.pause()
            previewTimer?.invalidate()
            previewTimer = nil
            isPlayingPreview = false
        } else {
            do {
                if previewPlayer == nil {
                    previewPlayer = try AVAudioPlayer(data: data)
                    previewPlayer?.prepareToPlay()
                }
                previewPlayer?.play()
                isPlayingPreview = true

                // Start progress timer
                previewTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
                    guard let player = previewPlayer else { return }
                    if player.isPlaying {
                        previewProgress = player.currentTime / player.duration
                    } else {
                        // Playback finished
                        isPlayingPreview = false
                        previewProgress = 0
                        previewTimer?.invalidate()
                        previewTimer = nil
                    }
                }
            } catch {
                print("Error playing preview: \(error)")
            }
        }
    }

    private func reRecord() {
        previewPlayer?.stop()
        previewTimer?.invalidate()
        previewTimer = nil
        previewPlayer = nil
        isPlayingPreview = false
        previewProgress = 0
        previewWaveformSamples = []
        recordedData = nil
        recordedDuration = 0
        isReviewing = false
        liveWaveformLevels = Array(repeating: 0.1, count: 40)
    }

    private func cleanup() {
        previewPlayer?.stop()
        previewTimer?.invalidate()
        previewTimer = nil
        previewPlayer = nil
        recorder.cancelRecording()
    }

    private func formatDuration(_ duration: Double) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

// MARK: - Preview
#Preview {
    VStack {
        EditorToolbar(
            onAddPhoto: {},
            onAddVideo: {},
            onAddVoiceNote: {},
            onDismissKeyboard: {},
            onBold: {},
            onItalic: {},
            onUnderline: {},
            onBulletList: {},
            isBoldActive: true,
            isItalicActive: false,
            isUnderlineActive: true
        )

        EditorToolbar(
            onAddPhoto: {},
            onAddVideo: {},
            onAddVoiceNote: {},
            onDismissKeyboard: {}
        )
    }
}
