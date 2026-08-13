//
//  CharacterView.swift
//  ArabAI
//
//  Animated character with Rive + Lip Sync
//

import SwiftUI
import RiveRuntime  // Rive iOS SDK

/// Animated character view with lip sync support
struct CharacterView: View {

    // MARK: - Properties

    /// Character state for animation
    @Binding var characterState: CharacterState

    /// Current viseme for lip sync
    @Binding var currentViseme: Viseme

    /// Rive view model (manages animation)
    @StateObject private var riveViewModel = RiveViewModel(fileName: "character_chibi")

    // MARK: - Body

    var body: some View {
        ZStack {
            // Rive animation view
            riveViewModel.view()
                .aspectRatio(contentMode: .fit)
                .frame(width: 200, height: 200)
                .onAppear {
                    setupRive()
                }
                .onChange(of: characterState) { newState in
                    updateCharacterState(newState)
                }
                .onChange(of: currentViseme) { newViseme in
                    updateViseme(newViseme)
                }
        }
    }

    // MARK: - Rive Setup

    private func setupRive() {
        // Load Rive file (character_chibi.riv)
        // File should be in app bundle after Phase 2

        print("🎨 Character view loaded")

        // Set initial state
        updateCharacterState(characterState)
        updateViseme(currentViseme)
    }

    // MARK: - State Updates

    /// Update character animation state (idle, listening, speaking, etc.)
    private func updateCharacterState(_ state: CharacterState) {
        guard let stateMachine = riveViewModel.stateMachine else {
            print("⚠️ Rive state machine not ready")
            return
        }

        // Trigger state transition in Rive
        switch state {
        case .idle:
            stateMachine.setInput("state", value: "idle")
        case .listening:
            stateMachine.setInput("state", value: "listening")
        case .speaking:
            stateMachine.setInput("state", value: "speaking")
        case .thinking:
            stateMachine.setInput("state", value: "thinking")
        case .happy:
            stateMachine.setInput("state", value: "happy")
        }

        print("🎭 Character state: \(state)")
    }

    /// Update mouth shape (viseme) for lip sync
    private func updateViseme(_ viseme: Viseme) {
        guard let stateMachine = riveViewModel.stateMachine else {
            return
        }

        // Set viseme input in Rive
        // The Rive file should have a "viseme" input that controls mouth shape
        stateMachine.setInput("viseme", value: viseme.rawValue)

        // Debug: Only log when viseme changes
        // (Avoid flooding console at 60 FPS)
        // print("👄 Viseme: \(viseme.rawValue)")
    }
}

// MARK: - Character State

/// Character animation states
enum CharacterState: String {
    case idle = "idle"           // Neutral, breathing
    case listening = "listening"  // Attentive, focused
    case speaking = "speaking"    // Talking (lip sync active)
    case thinking = "thinking"    // Pondering, processing
    case happy = "happy"          // Positive feedback
}

// MARK: - Preview

struct CharacterView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.black

            CharacterView(
                characterState: .constant(.idle),
                currentViseme: .constant(.rest)
            )
        }
    }
}
