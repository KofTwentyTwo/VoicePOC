import Foundation
import AppKit

/// Global hotkey listener.
///
/// Uses `NSEvent.addGlobalMonitorForEvents` for both `.keyDown` and `.keyUp`
/// so callers can support both toggle (act on press) and push-to-talk (act
/// on press + release) UX. Requires the user to grant Input Monitoring (or
/// Accessibility) permission; system prompts automatically on first use.
///
/// If the global monitor cannot be installed (sandboxed, no permission, etc.)
/// the monitor logs a warning and does nothing.
public final class HotkeyMonitor: @unchecked Sendable {
    public let keyCode: UInt16
    private let onKeyDown: @Sendable () -> Void
    private let onKeyUp: (@Sendable () -> Void)?
    private var globalDownMonitor: Any?
    private var globalUpMonitor: Any?
    private var localDownMonitor: Any?
    private var localUpMonitor: Any?

    /// - Parameters:
    ///   - keyCode: macOS virtual key code. Default `122` = F1.
    ///   - onKeyDown: fires on press. Always called.
    ///   - onKeyUp: optional — fires on release. Pass `nil` for toggle-style
    ///     UX where only the press matters.
    public init(keyCode: UInt16 = 122,
                onKeyDown: @escaping @Sendable () -> Void,
                onKeyUp: (@Sendable () -> Void)? = nil) {
        self.keyCode = keyCode
        self.onKeyDown = onKeyDown
        self.onKeyUp = onKeyUp
    }

    /// Install the global + local NSEvent monitors. Idempotent.
    public func start() {
        guard globalDownMonitor == nil else { return }
        let kc = self.keyCode
        let downCB = self.onKeyDown
        let upCB = self.onKeyUp

        let down: (NSEvent) -> Void = { event in
            if event.keyCode == kc { downCB() }
        }
        let up: (NSEvent) -> Void = { event in
            if event.keyCode == kc { upCB?() }
        }

        globalDownMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown, handler: down)
        if upCB != nil {
            globalUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyUp, handler: up)
        }
        if globalDownMonitor == nil {
            LogStream.shared.log("HotkeyMonitor: failed to install global monitor — grant Input Monitoring permission",
                                  level: .warn, source: .app)
        } else {
            let modeStr = upCB == nil ? "press-only" : "press+release"
            LogStream.shared.log("HotkeyMonitor: installed (keyCode=\(kc), mode=\(modeStr))", source: .app)
        }

        // Local monitor catches presses when this process is the active app.
        localDownMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            down(event); return event
        }
        if upCB != nil {
            localUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyUp) { event in
                up(event); return event
            }
        }
    }

    public func stop() {
        for m in [globalDownMonitor, globalUpMonitor, localDownMonitor, localUpMonitor] {
            if let m { NSEvent.removeMonitor(m) }
        }
        globalDownMonitor = nil; globalUpMonitor = nil
        localDownMonitor = nil; localUpMonitor = nil
        LogStream.shared.log("HotkeyMonitor: stopped", source: .app)
    }

    deinit {
        for m in [globalDownMonitor, globalUpMonitor, localDownMonitor, localUpMonitor] {
            if let m { NSEvent.removeMonitor(m) }
        }
    }
}
