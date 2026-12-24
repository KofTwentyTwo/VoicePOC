import SwiftUI
import AppKit

/// VoicePOC's About panel — mirrors VisionPOC's structure.
public struct AboutView: View {
    private let appVersion: String = {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "0.1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "v\(short) (build \(build))"
    }()

    private let cyan = Color(red: 0.20, green: 0.95, blue: 1.00)
    private let mint = Color(red: 0.30, green: 1.00, blue: 0.80)
    private let amber = Color(red: 1.00, green: 0.75, blue: 0.20)
    private let magenta = Color(red: 1.00, green: 0.45, blue: 0.85)

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                Divider().background(Color(white: 0.18))

                section(title: "WHAT IT IS", accent: cyan) {
                    line("Local-first macOS voice assistant proof-of-concept. Press F1 anywhere on your Mac and have a conversation with JARVIS — all running on-device: Whisper for speech-to-text, Silero for end-of-turn detection, Ollama for the LLM, AVSpeech for the reply. No cloud STT, no cloud LLM, no network traffic outside localhost:11434.")
                    line("Sibling to MetalPOC (Jarvis HUD spine) and VisionPOC (vision stack) under the Kingsrook Jarvis program.")
                }

                section(title: "SPEECH-TO-TEXT", accent: mint) {
                    bullet("WhisperKit (argmax-oss-swift)",
                           detail: "OpenAI Whisper running 100% on-device via CoreML. Default model: openai_whisper-base (~150 MB). Handles every accent — that's why this build replaced the openWakeWord wake-word path that didn't generalize.")
                    bullet("Silero VAD v6.2.1",
                           detail: "Voice activity detection on 512-sample / 32 ms frames. Gates end-of-turn after a configurable silence window (default 800 ms).")
                }

                section(title: "LLM", accent: amber) {
                    bullet("Ollama @ http://localhost:11434",
                           detail: "Default model: gemma4:latest (9.6 GB). Streamed NDJSON response, tokens flow to the HUD as they arrive. Configurable in Settings.")
                }

                section(title: "TEXT-TO-SPEECH", accent: magenta) {
                    bullet("AVSpeechSynthesizer",
                           detail: "Prefers a Premium English voice if installed; falls back to Enhanced then default. Word-boundary callbacks drive the HUD orb's pulse.")
                }

                section(title: "INPUT", accent: cyan) {
                    bullet("Global F1 hotkey",
                           detail: "NSEvent.addGlobalMonitorForEvents. Requires Input Monitoring / Accessibility permission. Conversation → Toggle Conversation in the menu bar does the same thing.")
                }

                section(title: "LICENSE", accent: Color(white: 0.65)) {
                    line("MIT License · Copyright © 2026 James Maes")
                    link("github.com/KofTwentyTwo/VoicePOC",
                         url: URL(string: "https://github.com/KofTwentyTwo/VoicePOC")!)
                }

                section(title: "BUILT WITH", accent: Color(white: 0.65)) {
                    line("Claude Opus + Claude Code — Anthropic")
                    line("XcodeGen · Swift 6 toolchain · SwiftUI")
                }

                Spacer(minLength: 8)
            }
            .padding(20)
        }
        .frame(minWidth: 460, idealWidth: 540, minHeight: 480, idealHeight: 620)
        .background(Color(white: 0.06))
    }

    @ViewBuilder
    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("VOICEPOC")
                .font(.system(size: 28, weight: .heavy, design: .monospaced))
                .tracking(4)
                .foregroundStyle(cyan)
            HStack(spacing: 12) {
                Text(appVersion).font(.system(.body, design: .monospaced)).foregroundStyle(.secondary)
                Text("·").foregroundStyle(.secondary)
                Text("Kingsrook Jarvis Program").font(.system(.body, design: .monospaced)).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func section<Content: View>(title: String, accent: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .tracking(2)
                .foregroundStyle(accent)
            content()
        }
    }

    @ViewBuilder
    private func line(_ text: String) -> some View {
        Text(text)
            .font(.system(.callout))
            .foregroundStyle(.primary.opacity(0.92))
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func bullet(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("›").foregroundStyle(.secondary)
                Text(title).font(.system(.callout, weight: .medium)).foregroundStyle(.primary)
            }
            Text(detail)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .padding(.leading, 16)
        }
    }

    @ViewBuilder
    private func link(_ text: String, url: URL) -> some View {
        Button {
            NSWorkspace.shared.open(url)
        } label: {
            Text(text)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(Color(red: 0.20, green: 0.95, blue: 1.00))
        }
        .buttonStyle(.plain)
    }
}
