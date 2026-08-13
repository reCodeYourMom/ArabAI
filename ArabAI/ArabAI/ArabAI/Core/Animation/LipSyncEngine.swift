//
//  LipSyncEngine.swift
//  ArabAI
//
//  Lip sync engine for character animation
//  Synchronizes mouth shapes (visemes) with audio playback
//

import Foundation
import AVFoundation

/// Mouth shapes for lip sync animation
enum Viseme: String, CaseIterable {
    case rest = "rest"          // Neutral/closed
    case a = "a"                // Open: ا، ع، ح
    case e = "e"                // Front: ي، إ
    case o = "o"                // Rounded: و
    case m = "m"                // Bilabial: ب، م، ف
    case s = "s"                // Teeth: س، ص، ش
    case t = "t"                // Tongue-teeth: ت، د، ط
    case k = "k"                // Throat: ك، ق، غ
    case r = "r"                // Liquid: ر، ل
    case n = "n"                // Nasal: ن
    case h = "h"                // Aspirated: ه، ح
}

/// Phoneme timing data
struct PhonemeEvent {
    let phoneme: String
    let viseme: Viseme
    let startTimeMs: Double
    let endTimeMs: Double
    let durationMs: Double

    var startTimeSeconds: Double {
        startTimeMs / 1000.0
    }

    var endTimeSeconds: Double {
        endTimeMs / 1000.0
    }
}

/// Lip sync engine - synchronizes visemes with audio playback
class LipSyncEngine {

    // MARK: - Properties

    /// Current viseme being displayed
    private(set) var currentViseme: Viseme = .rest

    /// Sequence of phoneme events
    private var phonemeSequence: [PhonemeEvent] = []

    /// Index of current phoneme
    private var currentPhonemeIndex: Int = 0

    /// High-precision timer for viseme updates
    private var syncTimer: Timer?

    /// Audio playback start time reference
    private var playbackStartTime: Date?

    /// Callback when viseme changes
    var onVisemeChanged: ((Viseme) -> Void)?

    // MARK: - Configuration

    /// Update frequency (60 FPS for smooth animation)
    private let updateIntervalSeconds: TimeInterval = 1.0 / 60.0

    /// Anticipation time - change viseme slightly before audio (natural look)
    private let anticipationMs: Double = 30.0

    // MARK: - Initialization

    init() {
        // Initialize with rest state
        currentViseme = .rest
    }

    // MARK: - Public Methods

    /// Load phoneme sequence for upcoming audio
    /// - Parameter alignmentData: Array of phoneme timing data from backend
    func loadPhonemeSequence(_ alignmentData: [[String: Any]]) {
        phonemeSequence.removeAll()

        for data in alignmentData {
            guard let phonemeStr = data["phoneme"] as? String,
                  let startMs = data["start_ms"] as? Double,
                  let endMs = data["end_ms"] as? Double else {
                continue
            }

            let viseme = mapPhonemeToViseme(phonemeStr)
            let duration = endMs - startMs

            let event = PhonemeEvent(
                phoneme: phonemeStr,
                viseme: viseme,
                startTimeMs: startMs,
                endTimeMs: endMs,
                durationMs: duration
            )

            phonemeSequence.append(event)
        }

        print("📝 Loaded \(phonemeSequence.count) phoneme events")
    }

    /// Start synchronization with audio playback
    func startSync() {
        guard !phonemeSequence.isEmpty else {
            print("⚠️ No phoneme sequence loaded")
            return
        }

        // Record playback start time
        playbackStartTime = Date()
        currentPhonemeIndex = 0

        // Start high-frequency timer
        syncTimer = Timer.scheduledTimer(
            withTimeInterval: updateIntervalSeconds,
            repeats: true
        ) { [weak self] _ in
            self?.updateViseme()
        }

        print("▶️ Lip sync started - \(phonemeSequence.count) phonemes")
    }

    /// Stop synchronization
    func stopSync() {
        syncTimer?.invalidate()
        syncTimer = nil
        playbackStartTime = nil
        currentPhonemeIndex = 0

        // Return to rest state
        setViseme(.rest)

        print("⏹ Lip sync stopped")
    }

    /// Reset engine
    func reset() {
        stopSync()
        phonemeSequence.removeAll()
        setViseme(.rest)
    }

    // MARK: - Private Methods

    /// Update viseme based on current playback time
    private func updateViseme() {
        guard let startTime = playbackStartTime else {
            return
        }

        // Calculate current playback time (in ms)
        let currentTimeMs = Date().timeIntervalSince(startTime) * 1000.0

        // Apply anticipation (show viseme slightly before audio)
        let adjustedTimeMs = currentTimeMs + anticipationMs

        // Find current phoneme
        while currentPhonemeIndex < phonemeSequence.count {
            let event = phonemeSequence[currentPhonemeIndex]

            // Check if we're in this phoneme's time window
            if adjustedTimeMs >= event.startTimeMs && adjustedTimeMs < event.endTimeMs {
                // Update viseme if changed
                if event.viseme != currentViseme {
                    setViseme(event.viseme)
                }
                return
            }

            // If current time is past this event, move to next
            if adjustedTimeMs >= event.endTimeMs {
                currentPhonemeIndex += 1
            } else {
                // We're between phonemes - show rest
                if currentViseme != .rest {
                    setViseme(.rest)
                }
                return
            }
        }

        // Reached end of sequence
        if currentViseme != .rest {
            setViseme(.rest)
        }
    }

    /// Set current viseme and notify observers
    private func setViseme(_ viseme: Viseme) {
        guard viseme != currentViseme else { return }

        currentViseme = viseme

        // Notify on main thread for UI updates
        DispatchQueue.main.async { [weak self] in
            self?.onVisemeChanged?(viseme)
        }

        print("👄 Viseme: \(viseme.rawValue)")
    }

    /// Map phoneme string to viseme enum
    private func mapPhonemeToViseme(_ phoneme: String) -> Viseme {
        // Use the same mapping as backend
        switch phoneme.uppercased() {
        case "A":
            return .a
        case "E", "I":
            return .e
        case "O":
            return .o
        case "M":
            return .m
        case "S":
            return .s
        case "T":
            return .t
        case "K":
            return .k
        case "R":
            return .r
        case "N":
            return .n
        case "H":
            return .h
        default:
            return .rest
        }
    }
}
