//
//  CharacterViewModel.swift
//  ArabAI
//
//  Character animation orchestration with lip sync
//

import Foundation
import SwiftUI
import Combine

/// Character animation view model
class CharacterViewModel: ObservableObject {

    // MARK: - Published State

    /// Current character animation state
    @Published var characterState: CharacterState = .idle

    /// Current viseme for lip sync
    @Published var currentViseme: Viseme = .rest

    /// Selected character (for future multi-character support)
    @Published var selectedCharacter: CharacterType = .tutor

    // MARK: - Components

    /// Lip sync engine
    let lipSyncEngine = LipSyncEngine()

    // MARK: - Initialization

    init() {
        setupLipSyncCallbacks()
    }

    // MARK: - Setup

    private func setupLipSyncCallbacks() {
        // Update viseme when lip sync engine changes it
        lipSyncEngine.onVisemeChanged = { [weak self] viseme in
            DispatchQueue.main.async {
                self?.currentViseme = viseme
            }
        }
    }

    // MARK: - Public Methods

    /// Update character state (called by ConversationViewModel)
    func setState(_ state: CharacterState) {
        DispatchQueue.main.async { [weak self] in
            self?.characterState = state
        }
    }

    /// Load phoneme sequence for upcoming speech
    func loadPhonemeSequence(_ alignmentData: [[String: Any]]) {
        lipSyncEngine.loadPhonemeSequence(alignmentData)
    }

    /// Start lip sync (when audio playback begins)
    func startLipSync() {
        lipSyncEngine.startSync()
        setState(.speaking)
    }

    /// Stop lip sync (when audio finishes)
    func stopLipSync() {
        lipSyncEngine.stopSync()
        setState(.idle)
    }

    /// Reset character to idle
    func reset() {
        lipSyncEngine.reset()
        setState(.idle)
    }

    // MARK: - Character Selection

    func selectCharacter(_ character: CharacterType) {
        selectedCharacter = character
        print("✅ Selected character: \(character.rawValue)")
        // TODO: Load different .riv file based on character
    }
}

// MARK: - Character Types

/// Available character types
enum CharacterType: String, CaseIterable {
    case tutor = "tutor"           // Main teacher
    case merchant = "merchant"      // Marketplace character
    case friend = "friend"          // Casual conversation
    case narrator = "narrator"      // Story mode

    var displayName: String {
        switch self {
        case .tutor:
            return "معلم"  // Teacher
        case .merchant:
            return "تاجر"  // Merchant
        case .friend:
            return "صديق"  // Friend
        case .narrator:
            return "راوي"  // Narrator
        }
    }

    var riveFileName: String {
        return "character_\(rawValue)"
    }
}
