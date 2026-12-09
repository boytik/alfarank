import Foundation
import UIKit
import AVFoundation

@MainActor final class NativeHaptics: HapticService {
    func play(_ event: HapticEvent) {
        switch event {
        case .selection: UISelectionFeedbackGenerator().selectionChanged()
        case .impact: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .success: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }
}

@MainActor final class NativeSounds: SoundService {
    private var player: AVAudioPlayer?
    func play(_ event: SoundEvent) {
        let name: String
        switch event {
        case .selection: name = "tap"
        case .tie: name = "whoosh"
        case .final: name = "fanfare"
        }
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return }
        do {
            // Ambient respects the silent switch and mixes with other audio.
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            player?.play()
        } catch { player = nil }
    }
}

@MainActor final class Feedback {
    private let haptics: any HapticService
    private let sounds: any SoundService
    init(haptics: any HapticService = NativeHaptics(), sounds: any SoundService = NativeSounds()) {
        self.haptics = haptics; self.sounds = sounds
    }
    func choice(settings: Settings, final: Bool) {
        if settings.haptics { haptics.play(final ? .success : .impact) }
        if settings.sound { sounds.play(final ? .final : .selection) }
    }
    func transition(settings: Settings, reducedMotion: Bool) {
        if settings.sound && !reducedMotion { sounds.play(.tie) }
    }
    func achievement(settings: Settings) {
        if settings.haptics { haptics.play(.impact) }
    }
    func undo(settings: Settings) {
        if settings.haptics { haptics.play(.selection) }
    }
}
