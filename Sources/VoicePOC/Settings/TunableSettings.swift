import Foundation
import Observation

/// Live-tunable voice-pipeline knobs surfaced in the Settings panel.
///
/// All values are persisted to `UserDefaults` so they survive across launches.
/// `didSet` writes the new value back; subsystems read either via this
/// `@Observable` (UI) or directly via `UserDefaults` (background services
/// reading on init). The defaults match `Path 3` spec values.
@Observable
@MainActor
public final class TunableSettings {
    public static let shared = TunableSettings()

    // MARK: - Conversation timing

    /// Milliseconds of trailing silence (after first detected speech) before
    /// the turn ends. Lower = snappier but cuts off mid-thought; higher =
    /// more natural pauses tolerated.
    public var endOfTurnSilenceMs: Int {
        didSet { UserDefaults.standard.set(endOfTurnSilenceMs, forKey: Keys.endOfTurnSilenceMs) }
    }

    /// Seconds of pre-speech silence before the conversation auto-ends.
    public var sessionIdleTimeoutSec: Double {
        didSet { UserDefaults.standard.set(sessionIdleTimeoutSec, forKey: Keys.sessionIdleTimeoutSec) }
    }

    /// VAD speech-probability threshold. Above this is "speech."
    public var vadThreshold: Double {
        didSet { UserDefaults.standard.set(vadThreshold, forKey: Keys.vadThreshold) }
    }

    // MARK: - LLM

    /// Ollama model name (must already be pulled).
    public var ollamaModel: String {
        didSet { UserDefaults.standard.set(ollamaModel, forKey: Keys.ollamaModel) }
    }

    /// System prompt prepended to every conversation.
    public var systemPrompt: String {
        didSet { UserDefaults.standard.set(systemPrompt, forKey: Keys.systemPrompt) }
    }

    // MARK: - Hotkey

    /// Virtual key code for the conversation toggle hotkey.
    public var hotkeyKeyCode: Int {
        didSet { UserDefaults.standard.set(hotkeyKeyCode, forKey: Keys.hotkeyKeyCode) }
    }

    // MARK: - Whisper

    /// One of: "tiny", "base", "small". Larger = more accurate, slower.
    public var whisperModelTier: String {
        didSet { UserDefaults.standard.set(whisperModelTier, forKey: Keys.whisperModelTier) }
    }

    // MARK: - Listen mode

    public enum ListenMode: String, Sendable, CaseIterable, Identifiable {
        /// F1 starts conversation, F1 again ends it. Multi-turn within session.
        case toggle = "toggle"
        /// Hold F1 to listen. Release to send turn → JARVIS replies → back to idle.
        /// Press again for the next turn.
        case pushToTalk = "ptt"
        /// No hotkey needed. The conversation runs continuously from app start.
        /// Use the menu (or hotkey) to stop.
        case alwaysOn = "alwaysOn"

        public var id: String { rawValue }
        public var label: String {
            switch self {
            case .toggle:     return "Toggle (F1 to start, F1 to stop)"
            case .pushToTalk: return "Push-to-talk (hold F1 to listen)"
            case .alwaysOn:   return "Always listening (no hotkey)"
            }
        }
    }

    public var listenMode: ListenMode {
        didSet { UserDefaults.standard.set(listenMode.rawValue, forKey: Keys.listenMode) }
    }

    // MARK: - Defaults

    private init() {
        let defs = UserDefaults.standard
        self.endOfTurnSilenceMs    = defs.object(forKey: Keys.endOfTurnSilenceMs) as? Int    ?? 800
        self.sessionIdleTimeoutSec = defs.object(forKey: Keys.sessionIdleTimeoutSec) as? Double ?? 10
        self.vadThreshold          = defs.object(forKey: Keys.vadThreshold) as? Double      ?? 0.5
        self.ollamaModel           = defs.string(forKey: Keys.ollamaModel)                  ?? "gemma4:latest"
        self.systemPrompt          = defs.string(forKey: Keys.systemPrompt)
            ?? "You are JARVIS, a helpful and witty assistant. Reply in one to two short, conversational sentences."
        self.hotkeyKeyCode         = defs.object(forKey: Keys.hotkeyKeyCode) as? Int        ?? 122  // F1
        self.whisperModelTier      = defs.string(forKey: Keys.whisperModelTier)             ?? "base"
        let storedMode = defs.string(forKey: Keys.listenMode) ?? ListenMode.toggle.rawValue
        self.listenMode            = ListenMode(rawValue: storedMode) ?? .toggle
    }

    /// Reset every value to its built-in default.
    public func resetToDefaults() {
        let defs = UserDefaults.standard
        for key in Keys.all { defs.removeObject(forKey: key) }
        self.endOfTurnSilenceMs = 800
        self.sessionIdleTimeoutSec = 10
        self.vadThreshold = 0.5
        self.ollamaModel = "gemma4:latest"
        self.systemPrompt = "You are JARVIS, a helpful and witty assistant. Reply in one to two short, conversational sentences."
        self.hotkeyKeyCode = 122
        self.whisperModelTier = "base"
        self.listenMode = .toggle
    }

    private enum Keys {
        static let endOfTurnSilenceMs    = "VPOC.endOfTurnSilenceMs"
        static let sessionIdleTimeoutSec = "VPOC.sessionIdleTimeoutSec"
        static let vadThreshold          = "VPOC.vadThreshold"
        static let ollamaModel           = "VPOC.ollamaModel"
        static let systemPrompt          = "VPOC.systemPrompt"
        static let hotkeyKeyCode         = "VPOC.hotkeyKeyCode"
        static let whisperModelTier      = "VPOC.whisperModelTier"
        static let listenMode            = "VPOC.listenMode"

        static let all: [String] = [
            endOfTurnSilenceMs, sessionIdleTimeoutSec, vadThreshold,
            ollamaModel, systemPrompt, hotkeyKeyCode, whisperModelTier, listenMode
        ]
    }
}
