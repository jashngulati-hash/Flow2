import AppKit
import BetterWisprCore

/// Listens for an extra mouse button press globally and toggles dictation hands-free style.
@MainActor
final class MouseShortcutMonitor {
    private var monitors: [Any] = []
    private(set) var button: Int?

    var onPress: (() -> Void)?

    var isRegistered: Bool { !monitors.isEmpty }

    func register(button: Int) throws {
        unregister()
        guard AXIsProcessTrusted() else { throw ShortcutError.accessibilityRequired }
        guard Self.isBindableButton(button), let shortcut = DictationShortcut.mouse(button: button) else {
            throw ShortcutError.needsKey
        }
        _ = shortcut
        self.button = button
        let handler: (NSEvent) -> Void = { [weak self] event in
            MainActor.assumeIsolated {
                guard let self, event.buttonNumber == button else { return }
                self.onPress?()
            }
        }
        guard let global = NSEvent.addGlobalMonitorForEvents(matching: Self.eventMask, handler: handler) else {
            throw ShortcutError.monitorUnavailable
        }
        monitors.append(global)
        let local = NSEvent.addLocalMonitorForEvents(matching: Self.eventMask) { event in
            handler(event)
            return event
        }
        monitors.append(local)
    }

    func unregister() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        button = nil
    }

    /// Side and extra buttons only; left click is for targeting fields.
    static func isBindableButton(_ button: Int) -> Bool { button >= 1 }

    static func buttonNumber(from event: NSEvent) -> Int? {
        switch event.type {
        case .rightMouseDown: 1
        case .otherMouseDown: Int(event.buttonNumber)
        default: nil
        }
    }

    private static let eventMask: NSEvent.EventTypeMask = [.rightMouseDown, .otherMouseDown]
}