import Foundation
import AVFoundation

/// Ereignisse des Trainingsablaufs, die angesagt werden können.
enum WorkoutEvent {
    case work(PlanItem, setNo: Int, isFirst: Bool)
    case rest(seconds: Int, next: PlanItem?, nextSetNo: Int)
    case halfway
    case countdown(Int)
    case finished
}

/// Sprachansagen (Deutsch). Andere Audioquellen wie Internetradio werden nur
/// leiser gestellt (Ducking), nicht pausiert, und danach wieder auf volle Lautstärke gebracht.
final class SpeechCoach: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = SpeechCoach()

    private let synthesizer = AVSpeechSynthesizer()
    private var queued = 0

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    var isEnabled: Bool {
        UserDefaults.standard.object(forKey: "voiceEnabled") as? Bool ?? true
    }

    var countdownEnabled: Bool {
        UserDefaults.standard.object(forKey: "voiceCountdown") as? Bool ?? true
    }

    // MARK: Ansagen

    func handle(_ event: WorkoutEvent) {
        switch event {
        case .work(let item, let setNo, let isFirst):
            var text = isFirst ? "Los geht's. " : ""
            text += item.exercise.name
            if item.sets > 1 { text += ". Satz \(setNo) von \(item.sets)" }
            if item.exercise.isTimed {
                text += ". \(item.target) Sekunden."
            } else {
                text += ". \(item.target) Wiederholungen."
            }
            speak(text, interrupt: true)

        case .rest(let seconds, let next, let nextSetNo):
            var text = seconds > 10 ? "Pause, \(seconds) Sekunden." : "Pause."
            if let next {
                text += " Als Nächstes: \(next.exercise.name)"
                if nextSetNo > 1 { text += ", Satz \(nextSetNo)" }
                text += "."
            }
            speak(text, interrupt: true)

        case .halfway:
            speak("Halbzeit.")

        case .countdown(let n):
            if countdownEnabled { speak("\(n)") }

        case .finished:
            speak("Geschafft! Gut gemacht.", interrupt: true)
        }
    }

    func speak(_ text: String, interrupt: Bool = false) {
        guard isEnabled else { return }
        if interrupt && synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        activateSession()

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "de-DE")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        queued += 1
        synthesizer.speak(utterance)
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    // MARK: Audio-Session

    private func activateSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
    }

    private func utteranceEnded() {
        DispatchQueue.main.async {
            self.queued = max(0, self.queued - 1)
            if self.queued == 0 {
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        utteranceEnded()
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        utteranceEnded()
    }
}
