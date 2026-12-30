import AudioToolbox
import UIKit

enum InspectionFeedback {
    static func trigger(alertType: String, strong: Bool) {
        let wantsVibrate = alertType == "vibration" || alertType == "both"
        let wantsSound = alertType == "sound" || alertType == "both"

        if wantsVibrate {
            if strong {
                let gen = UINotificationFeedbackGenerator()
                gen.notificationOccurred(.warning)
            } else {
                let gen = UIImpactFeedbackGenerator(style: .medium)
                gen.impactOccurred()
            }
        }

        if wantsSound {
            // System alert tones (1052/1073 are crisp short beeps on iOS)
            let soundID: SystemSoundID = strong ? 1053 : 1052
            AudioServicesPlaySystemSound(soundID)
        }
    }

    static func triggerReadyCue() {
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.impactOccurred()
    }
}
