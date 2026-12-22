//
//  VoiceNoteBlockView.swift
//  Planner
//
//  Created by Claude on 21/03/26.
//

import SwiftUI
import SwiftData
import AVFoundation

/// View for displaying and playing a voice note content block
struct VoiceNoteBlockView: View {
    let block: ContentBlock
    var onDelete: () -> Void

    @State private var isPlaying = false
    @State private var progress: Double = 0
    @State private var player: AVAudioPlayer?
    @State private var playbackTimer: Timer?
    @State private var playbackSpeed: Float = 1.0
    @StateObject private var waveformState = WaveformState()

    private let speedOptions: [Float] = [1.0, 1.5, 2.0]

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                // Play/Pause button
                Button(action: togglePlayback) {
                    ZStack {
                        Circle()
                            .fill(isPlaying ? Color.blue : Color.secondary.opacity(0.15))
                            .frame(width: 48, height: 48)

                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .font(.title3)
                            .foregroundColor(isPlaying ? .white : .primary)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    // Waveform
                    if waveformState.isLoading {
                        // Loading placeholder
                        WaveformPlaceholder()
                            .frame(height: 32)
                    } else {
                        AudioWaveformView(
                            samples: waveformState.samples,
                            progress: progress,
                            isPlaying: isPlaying,
                            activeColor: .blue,
                            inactiveColor: Color.secondary.opacity(0.25),
                            barWidth: 3,
                            barSpacing: 2
                        )
                        .frame(height: 32)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    seekToPosition(value.location.x, in: value.startLocation)
                                }
                        )
                    }

                    // Duration row
                    HStack {
                        Text(formattedCurrentTime)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .monospacedDigit()

                        Spacer()

                        // Speed button
                        Button(action: cycleSpeed) {
                            Text("\(playbackSpeed, specifier: "%.1f")x")
                                .font(.caption2)
                                .fontWeight(.semibold)
                                .foregroundColor(.blue)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.blue.opacity(0.1))
                                .clipShape(Capsule())
                        }

                        if let duration = block.media?.formattedDuration {
                            Text(duration)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .monospacedDigit()
                        }
                    }
                }
            }
            .padding(12)
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemGray6))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.secondary.opacity(0.1), lineWidth: 1)
        )
        .contextMenu {
            Button(role: .destructive, action: onDelete) {
                Label("Delete Voice Note", systemImage: "trash")
            }
        }
        .onAppear {
            loadWaveform()
        }
        .onDisappear {
            stopPlayback()
        }
    }

    // MARK: - Waveform Loading

    private func loadWaveform() {
        guard let media = block.media else { return }
        waveformState.loadSamples(from: media.data, sampleCount: 50)
    }

    // MARK: - Seek

    private func seekToPosition(_ x: CGFloat, in startLocation: CGPoint) {
        guard let player = player else {
            // Initialize player first if needed
            startPlayback()
            return
        }

        // Calculate the width of the waveform area
        // This is approximate - in production you'd use a GeometryReader
        let waveformWidth: CGFloat = 200 // Approximate width

        let seekProgress = max(0, min(1, x / waveformWidth))
        let seekTime = player.duration * seekProgress

        player.currentTime = seekTime
        progress = seekProgress
    }

    // MARK: - Computed Properties

    private var formattedCurrentTime: String {
        guard let player = player else { return "0:00" }
        let time = player.currentTime
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    // MARK: - Playback Controls

    private func togglePlayback() {
        if isPlaying {
            pausePlayback()
        } else {
            startPlayback()
        }
    }

    private func startPlayback() {
        guard let media = block.media else { return }

        // Initialize player if needed
        if player == nil {
            do {
                player = try AVAudioPlayer(data: media.data)
                player?.enableRate = true
                player?.rate = playbackSpeed
                player?.prepareToPlay()
            } catch {
                print("Error creating audio player: \(error)")
                return
            }
        }

        player?.play()
        isPlaying = true
        startProgressTimer()
    }

    private func pausePlayback() {
        player?.pause()
        isPlaying = false
        stopProgressTimer()
    }

    private func stopPlayback() {
        player?.stop()
        player = nil
        isPlaying = false
        progress = 0
        stopProgressTimer()
    }

    private func cycleSpeed() {
        guard let currentIndex = speedOptions.firstIndex(of: playbackSpeed) else {
            playbackSpeed = 1.0
            return
        }
        let nextIndex = (currentIndex + 1) % speedOptions.count
        playbackSpeed = speedOptions[nextIndex]
        player?.rate = playbackSpeed
    }

    // MARK: - Progress Timer

    private func startProgressTimer() {
        playbackTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            guard let player = player else { return }

            if player.isPlaying {
                progress = player.currentTime / player.duration
            } else {
                // Playback finished
                isPlaying = false
                progress = 0
                player.currentTime = 0
                stopProgressTimer()
            }
        }
    }

    private func stopProgressTimer() {
        playbackTimer?.invalidate()
        playbackTimer = nil
    }
}
