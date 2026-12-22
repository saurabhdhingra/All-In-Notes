//
//  AudioWaveformView.swift
//  Planner
//
//  Created by Saurabh Dhingra on 23/03/26.
//

import SwiftUI
import AVFoundation
import Accelerate

/// A view that displays an audio waveform visualization
struct AudioWaveformView: View {
    let samples: [Float]
    let progress: Double
    let isPlaying: Bool

    var activeColor: Color = .blue
    var inactiveColor: Color = Color.secondary.opacity(0.3)
    var barWidth: CGFloat = 3
    var barSpacing: CGFloat = 2
    var cornerRadius: CGFloat = 1.5

    var body: some View {
        GeometryReader { geometry in
            HStack(alignment: .center, spacing: barSpacing) {
                ForEach(Array(samples.enumerated()), id: \.offset) { index, sample in
                    let barProgress = Double(index) / Double(max(samples.count - 1, 1))
                    let isActive = barProgress <= progress

                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(isActive ? activeColor : inactiveColor)
                        .frame(
                            width: barWidth,
                            height: max(4, CGFloat(sample) * geometry.size.height)
                        )
                        .animation(
                            isPlaying ? .easeInOut(duration: 0.1) : nil,
                            value: isActive
                        )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
    }
}

/// A view that displays a live waveform during recording
struct LiveWaveformView: View {
    let levels: [Float]
    var color: Color = .red
    var barWidth: CGFloat = 3
    var barSpacing: CGFloat = 2

    var body: some View {
        GeometryReader { geometry in
            HStack(alignment: .center, spacing: barSpacing) {
                ForEach(Array(levels.enumerated()), id: \.offset) { index, level in
                    RoundedRectangle(cornerRadius: barWidth / 2)
                        .fill(color)
                        .frame(
                            width: barWidth,
                            height: max(4, CGFloat(level) * geometry.size.height * 0.9)
                        )
                        .animation(.easeOut(duration: 0.05), value: level)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
    }
}

// MARK: - Audio Analyzer

/// Utility class for extracting waveform samples from audio data
class AudioAnalyzer {
    /// Extract normalized amplitude samples from audio data
    /// - Parameters:
    ///   - data: The audio data (e.g., M4A file data)
    ///   - sampleCount: Number of samples to extract for the waveform
    /// - Returns: Array of normalized amplitude values (0.0 to 1.0)
    static func extractSamples(from data: Data, sampleCount: Int = 50) async -> [Float] {
        // Write data to temp file for AVAudioFile
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("m4a")

        do {
            try data.write(to: tempURL)
            defer { try? FileManager.default.removeItem(at: tempURL) }

            let audioFile = try AVAudioFile(forReading: tempURL)
            let format = audioFile.processingFormat
            let frameCount = AVAudioFrameCount(audioFile.length)

            guard frameCount > 0 else { return generatePlaceholderSamples(count: sampleCount) }

            guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
                return generatePlaceholderSamples(count: sampleCount)
            }

            try audioFile.read(into: buffer)

            guard let floatData = buffer.floatChannelData?[0] else {
                return generatePlaceholderSamples(count: sampleCount)
            }

            let totalSamples = Int(buffer.frameLength)
            let samplesPerBar = max(1, totalSamples / sampleCount)

            var result: [Float] = []

            for i in 0..<sampleCount {
                let start = i * samplesPerBar
                let end = min(start + samplesPerBar, totalSamples)

                if start >= totalSamples { break }

                // Calculate RMS for this segment
                var sum: Float = 0
                for j in start..<end {
                    let sample = floatData[j]
                    sum += sample * sample
                }
                let rms = sqrt(sum / Float(end - start))

                // Normalize and apply a curve for better visualization
                let normalized = min(1.0, rms * 3.0) // Amplify for visibility
                let curved = pow(normalized, 0.7) // Apply curve for better visual distribution
                result.append(max(0.15, curved)) // Minimum height for visual consistency
            }

            return result

        } catch {
            print("Error analyzing audio: \(error)")
            return generatePlaceholderSamples(count: sampleCount)
        }
    }

    /// Generate placeholder samples when audio analysis fails
    private static func generatePlaceholderSamples(count: Int) -> [Float] {
        (0..<count).map { i in
            let phase = Float(i) / Float(count) * .pi * 4
            return 0.3 + 0.2 * sin(phase) + 0.1 * sin(phase * 2.7)
        }
    }
}

// MARK: - Waveform State Manager

/// Observable object that manages waveform state for a voice note
@MainActor
class WaveformState: ObservableObject {
    @Published var samples: [Float] = []
    @Published var isLoading = true

    func loadSamples(from data: Data, sampleCount: Int = 50) {
        isLoading = true
        Task {
            let extractedSamples = await AudioAnalyzer.extractSamples(from: data, sampleCount: sampleCount)
            await MainActor.run {
                self.samples = extractedSamples
                self.isLoading = false
            }
        }
    }
}

// MARK: - Waveform Placeholder

/// Animated placeholder shown while waveform is loading
struct WaveformPlaceholder: View {
    @State private var isAnimating = false

    var body: some View {
        GeometryReader { geometry in
            HStack(alignment: .center, spacing: 2) {
                ForEach(0..<50, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(Color.secondary.opacity(0.2))
                        .frame(width: 3, height: placeholderHeight(for: index))
                        .animation(
                            Animation
                                .easeInOut(duration: 0.6)
                                .repeatForever(autoreverses: true)
                                .delay(Double(index) * 0.02),
                            value: isAnimating
                        )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .onAppear {
            isAnimating = true
        }
    }

    private func placeholderHeight(for index: Int) -> CGFloat {
        let phase = Float(index) / 50 * .pi * 3
        let base: CGFloat = isAnimating ? 8 : 4
        let variation: CGFloat = isAnimating ? 16 : 8
        return base + variation * CGFloat(sin(phase) * 0.5 + 0.5)
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 40) {
        // Static waveform
        AudioWaveformView(
            samples: (0..<50).map { i in
                let phase = Float(i) / 50 * .pi * 4
                return 0.3 + 0.4 * sin(phase) + 0.2 * sin(phase * 2.3)
            },
            progress: 0.6,
            isPlaying: false
        )
        .frame(height: 40)
        .padding()

        // Loading placeholder
        WaveformPlaceholder()
            .frame(height: 32)
            .padding()

        // Live recording waveform
        LiveWaveformView(
            levels: (0..<30).map { _ in Float.random(in: 0.2...0.9) }
        )
        .frame(height: 60)
        .padding()
    }
    .padding()
}
