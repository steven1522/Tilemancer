import AppKit
import ApplicationServices

/// Thin, typed wrappers over the C Accessibility API. Every window move in
/// Tilemancer goes through here — the same mechanism Rectangle and Magnet use.
enum AX {

    // MARK: - Permission

    /// Whether this process currently holds the Accessibility (TCC) grant.
    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Asks the system to show the standard "grant Accessibility access" prompt.
    @discardableResult
    static func requestTrust() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    static func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    // MARK: - Attribute reads

    private static func copy(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else {
            return nil
        }
        return value
    }

    static func string(_ element: AXUIElement, _ attribute: String) -> String? {
        copy(element, attribute) as? String
    }

    static func bool(_ element: AXUIElement, _ attribute: String) -> Bool {
        (copy(element, attribute) as? Bool) ?? false
    }

    static func elements(_ element: AXUIElement, _ attribute: String) -> [AXUIElement] {
        (copy(element, attribute) as? [AXUIElement]) ?? []
    }

    private static func axValue(_ element: AXUIElement, _ attribute: String) -> AXValue? {
        guard let value = copy(element, attribute), CFGetTypeID(value) == AXValueGetTypeID() else {
            return nil
        }
        return (value as! AXValue)
    }

    static func point(_ element: AXUIElement, _ attribute: String) -> CGPoint? {
        guard let value = axValue(element, attribute) else { return nil }
        var point = CGPoint.zero
        guard AXValueGetValue(value, .cgPoint, &point) else { return nil }
        return point
    }

    static func size(_ element: AXUIElement, _ attribute: String) -> CGSize? {
        guard let value = axValue(element, attribute) else { return nil }
        var size = CGSize.zero
        guard AXValueGetValue(value, .cgSize, &size) else { return nil }
        return size
    }

    /// A window's current frame in global (top-left origin, y-down) coordinates.
    static func frame(of window: AXUIElement) -> CGRect? {
        guard let origin = point(window, kAXPositionAttribute),
              let size = size(window, kAXSizeAttribute) else { return nil }
        return CGRect(origin: origin, size: size)
    }

    static func isSettable(_ element: AXUIElement, _ attribute: String) -> Bool {
        var settable: DarwinBoolean = false
        guard AXUIElementIsAttributeSettable(element, attribute as CFString, &settable) == .success else {
            return false
        }
        return settable.boolValue
    }

    // MARK: - Attribute writes

    @discardableResult
    private static func set(_ element: AXUIElement, _ attribute: String, _ value: AXValue) -> Bool {
        AXUIElementSetAttributeValue(element, attribute as CFString, value) == .success
    }

    /// Moves and resizes a window to `frame` (global, top-left origin).
    ///
    /// Position and size are written twice on purpose: many apps clamp a resize
    /// against the screen the window currently sits on, so the first pass may be
    /// partially rejected. Setting position first, then size, then re-asserting
    /// both converges for apps with minimum sizes (Xcode, Terminal, Slack).
    @discardableResult
    static func setFrame(_ window: AXUIElement, to frame: CGRect) -> Bool {
        var origin = frame.origin
        var size = frame.size
        guard let originValue = AXValueCreate(.cgPoint, &origin),
              let sizeValue = AXValueCreate(.cgSize, &size) else { return false }

        set(window, kAXPositionAttribute, originValue)
        set(window, kAXSizeAttribute, sizeValue)
        set(window, kAXPositionAttribute, originValue)
        let ok = set(window, kAXSizeAttribute, sizeValue)
        return ok
    }
}
