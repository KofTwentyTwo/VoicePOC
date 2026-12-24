import SwiftUI
import Observation

/// The VoicePOC Settings panel. Bound to `TunableSettings.shared`. Changes
/// apply immediately for next-turn semantics — the running conversation
/// keeps the values it started with. Restart conversation (F1 twice) to
/// pick up changes mid-session.
public struct SettingsView: View {
    @State private var settings = TunableSettings.shared

    /// Closure provided by AppDelegate to surface boot info (current Whisper
    /// model loaded, voice in use, Ollama health) read-only.
    public var infoProvider: (@MainActor () -> SettingsInfo)?

    public init(infoProvider: (@MainActor () -> SettingsInfo)? = nil) {
        self.infoProvider = infoProvider
    }

    public struct SettingsInfo: Sendable, Equatable {
        public let activeWhisperModel: String
        public let activeTTSVoice: String
        public let ollamaReachable: Bool
        public let availableOllamaModels: [String]
        public init(activeWhisperModel: String, activeTTSVoice: String,
                    ollamaReachable: Bool, availableOllamaModels: [String]) {
            self.activeWhisperModel = activeWhisperModel
            self.activeTTSVoice = activeTTSVoice
            self.ollamaReachable = ollamaReachable
            self.availableOllamaModels = availableOllamaModels
        }
        public static let empty = SettingsInfo(
            activeWhisperModel: "—", activeTTSVoice: "—",
            ollamaReachable: false, availableOllamaModels: []
        )
    }

    @State private var info: SettingsInfo = .empty
    private let refresh = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header

                section("CONVERSATION TIMING", accent: cyan) {
                    intStepper(
                        label: "End-of-turn silence",
                        value: Binding(get: { settings.endOfTurnSilenceMs },
                                       set: { settings.endOfTurnSilenceMs = $0 }),
                        range: 200...3000,
                        step: 100,
                        suffix: "ms",
                        help: "After the last detected speech frame, wait this long before considering the turn over."
                    )
                    doubleStepper(
                        label: "Idle timeout",
                        value: Binding(get: { settings.sessionIdleTimeoutSec },
                                       set: { settings.sessionIdleTimeoutSec = $0 }),
                        range: 3...60,
                        step: 1,
                        suffix: "s",
                        help: "If no speech is heard within this many seconds of pressing F1, the conversation ends."
                    )
                    slider(
                        label: "VAD threshold",
                        value: Binding(get: { settings.vadThreshold },
                                       set: { settings.vadThreshold = $0 }),
                        range: 0.1...0.9,
                        format: "%.2f",
                        help: "Silero VAD probability above this counts as speech. Lower = more sensitive."
                    )
                }

                section("LLM", accent: mint) {
                    HStack {
                        Text("Model").frame(width: 140, alignment: .leading).foregroundStyle(.secondary)
                        TextField("gemma4:latest", text: Binding(get: { settings.ollamaModel },
                                                                  set: { settings.ollamaModel = $0 }))
                            .textFieldStyle(.roundedBorder)
                            .font(.system(.body, design: .monospaced))
                    }
                    if !info.availableOllamaModels.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Available locally:")
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary)
                            ForEach(info.availableOllamaModels, id: \.self) { m in
                                Button(m) { settings.ollamaModel = m }
                                    .buttonStyle(.link)
                                    .font(.system(.caption, design: .monospaced))
                            }
                        }
                        .padding(.leading, 140)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("System prompt").foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                        TextEditor(text: Binding(get: { settings.systemPrompt },
                                                 set: { settings.systemPrompt = $0 }))
                            .font(.system(.body, design: .monospaced))
                            .frame(minHeight: 72, maxHeight: 120)
                            .border(Color(white: 0.18))
                    }
                }

                section("SPEECH-TO-TEXT", accent: amber) {
                    Picker("Whisper model",
                           selection: Binding(get: { settings.whisperModelTier },
                                              set: { settings.whisperModelTier = $0 })) {
                        Text("tiny — fastest, lowest accuracy").tag("tiny")
                        Text("base — balanced (default)").tag("base")
                        Text("small — most accurate, slower").tag("small")
                    }
                    .pickerStyle(.radioGroup)
                    Text("Currently loaded: \(info.activeWhisperModel) — restart the app to apply a model change.")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                section("LISTEN MODE", accent: Color(red: 0.60, green: 0.85, blue: 1.00)) {
                    Picker("Mode",
                           selection: Binding(get: { settings.listenMode },
                                              set: { settings.listenMode = $0 })) {
                        ForEach(TunableSettings.ListenMode.allCases) { m in
                            Text(m.label).tag(m)
                        }
                    }
                    .pickerStyle(.radioGroup)
                    Text(modeHelp(settings.listenMode))
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                section("HOTKEY", accent: magenta) {
                    intStepper(
                        label: "Toggle key code",
                        value: Binding(get: { settings.hotkeyKeyCode },
                                       set: { settings.hotkeyKeyCode = $0 }),
                        range: 0...127,
                        step: 1,
                        suffix: "",
                        help: "macOS virtual key code. 122 = F1, 120 = F2, 99 = F3, etc."
                    )
                    Text("Restart the app to apply a hotkey change.")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                section("CURRENT", accent: Color(white: 0.65)) {
                    kvRow("Whisper", info.activeWhisperModel)
                    kvRow("TTS voice", info.activeTTSVoice)
                    kvRow("Ollama", info.ollamaReachable ? "reachable" : "UNREACHABLE")
                }

                HStack {
                    Spacer()
                    Button("Reset to Defaults") {
                        settings.resetToDefaults()
                    }
                    .controlSize(.regular)
                }

                Spacer(minLength: 8)
            }
            .padding(20)
        }
        .frame(minWidth: 480, idealWidth: 580, minHeight: 520, idealHeight: 700)
        .background(Color(white: 0.06))
        .onAppear { refreshInfo() }
        .onReceive(refresh) { _ in refreshInfo() }
    }

    private func refreshInfo() {
        info = infoProvider?() ?? info
    }

    private func modeHelp(_ mode: TunableSettings.ListenMode) -> String {
        switch mode {
        case .toggle:
            return "Press F1 once to start a conversation; press again to stop. Stays in conversation across many turns until you stop it or the idle timeout fires."
        case .pushToTalk:
            return "Hold F1 to record your turn. Release F1 to send it to JARVIS. After each reply, you're back to idle until you hold F1 again."
        case .alwaysOn:
            return "VoicePOC listens continuously starting at app launch. Every turn flows automatically. Use the menu (or F1) to stop. CPU/battery cost is higher."
        }
    }

    // MARK: - Style helpers (mirrors AboutView)

    private var cyan: Color    { Color(red: 0.20, green: 0.95, blue: 1.00) }
    private var mint: Color    { Color(red: 0.30, green: 1.00, blue: 0.80) }
    private var amber: Color   { Color(red: 1.00, green: 0.75, blue: 0.20) }
    private var magenta: Color { Color(red: 1.00, green: 0.45, blue: 0.85) }

    @ViewBuilder
    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("VOICEPOC SETTINGS")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .tracking(2)
                .foregroundStyle(cyan)
            Text("Changes apply on the next conversation turn unless noted.")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, accent: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(2)
                .foregroundStyle(accent)
            content()
        }
    }

    @ViewBuilder
    private func intStepper(label: String, value: Binding<Int>, range: ClosedRange<Int>, step: Int, suffix: String, help: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label).frame(width: 140, alignment: .leading).foregroundStyle(.secondary)
                Stepper(value: value, in: range, step: step) {
                    Text("\(value.wrappedValue)\(suffix.isEmpty ? "" : " " + suffix)")
                        .font(.system(.body, design: .monospaced))
                }
            }
            Text(help)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .padding(.leading, 140)
        }
    }

    @ViewBuilder
    private func doubleStepper(label: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double, suffix: String, help: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label).frame(width: 140, alignment: .leading).foregroundStyle(.secondary)
                Stepper(value: value, in: range, step: step) {
                    Text("\(Int(value.wrappedValue))\(suffix.isEmpty ? "" : " " + suffix)")
                        .font(.system(.body, design: .monospaced))
                }
            }
            Text(help)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .padding(.leading, 140)
        }
    }

    @ViewBuilder
    private func slider(label: String, value: Binding<Double>, range: ClosedRange<Double>, format: String, help: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label).frame(width: 140, alignment: .leading).foregroundStyle(.secondary)
                Slider(value: value, in: range)
                Text(String(format: format, value.wrappedValue))
                    .font(.system(.body, design: .monospaced))
                    .frame(width: 52, alignment: .trailing)
            }
            Text(help)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .padding(.leading, 140)
        }
    }

    @ViewBuilder
    private func kvRow(_ key: String, _ value: String) -> some View {
        HStack {
            Text(key).frame(width: 140, alignment: .leading).foregroundStyle(.secondary)
            Text(value).font(.system(.body, design: .monospaced))
            Spacer()
        }
    }
}
