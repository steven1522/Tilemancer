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

    // MARK: - Applications

    /// How long any one call to another app may block.
    ///
    /// The system default is several seconds, and a busy app really does take
    /// them: a running Godot editor answered a single window query in 1.9
    /// seconds, which the user feels as a stalled menu. Nothing Tilemancer asks
    /// for is worth waiting on that long — an app that can't answer promptly is
    /// left out of the arrangement instead of holding up every other window.
    static let messagingTimeout: Float = 0.25

    /// The app-level element to read windows from, with the timeout applied.
    /// The timeout carries to the window elements read through it.
    static func application(_ pid: pid_t, timeout: Float = messagingTimeout) -> AXUIElement {
        let element = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(element, timeout)
        return element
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

    static func elements(_ element: AXUIElement, _ attribute: String) -> [AXUIElement] {
        (copy(element, attribute) as? [AXUIElement]) ?? []
    }

    static func element(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
        guard let value = copy(element, attribute), CFGetTypeID(value) == AXUIElementGetTypeID() else {
            return nil
        }
        return (value as! AXUIElement)
    }

    // MARK: - Batched reads

    /// Several attributes in a single round trip.
    ///
    /// Every read is IPC answered on the other app's main thread, so the number
    /// of round trips — not the number of attributes — is what costs time. A
    /// busy Godot editor answers in about 200ms whether it is asked for one
    /// attribute or four, which turns four reads into 800ms or 200ms depending
    /// only on how they are asked for.
    private static func values(_ element: AXUIElement, _ attributes: [String]) -> [AnyObject]? {
        var raw: CFArray?
        guard AXUIElementCopyMultipleAttributeValues(element,
                                                     attributes as CFArray,
                                                     AXCopyMultipleAttributeOptions(),
                                                     &raw) == .success,
              let values = raw as? [AnyObject],
              values.count == attributes.count else { return nil }
        return values
    }

    /// An attribute that failed comes back as an error value rather than being
    /// left out, so the array always lines up with what was asked for.
    private static func axValue(_ value: AnyObject, _ type: AXValueType) -> AXValue? {
        guard CFGetTypeID(value as CFTypeRef) == AXValueGetTypeID() else { return nil }
        let value = value as! AXValue
        return AXValueGetType(value) == type ? value : nil
    }

    private static func rect(origin: AnyObject, size: AnyObject) -> CGRect? {
        guard let originValue = axValue(origin, .cgPoint),
              let sizeValue = axValue(size, .cgSize) else { return nil }
        var point = CGPoint.zero
        var extent = CGSize.zero
        guard AXValueGetValue(originValue, .cgPoint, &point),
              AXValueGetValue(sizeValue, .cgSize, &extent) else { return nil }
        return CGRect(origin: point, size: extent)
    }

    /// A window's current frame in global (top-left origin, y-down) coordinates.
    static func frame(of window: AXUIElement) -> CGRect? {
        guard let values = values(window, [kAXPositionAttribute, kAXSizeAttribute]) else { return nil }
        return rect(origin: values[0], size: values[1])
    }

    /// Everything window discovery needs to know about a window, in one call.
    static func summary(of window: AXUIElement) -> (role: String?, subrole: String?, frame: CGRect?)? {
        guard let values = values(window, [kAXRoleAttribute,
                                           kAXSubroleAttribute,
                                           kAXPositionAttribute,
                                           kAXSizeAttribute]) else { return nil }
        return (values[0] as? String,
                values[1] as? String,
                rect(origin: values[2], size: values[3]))
    }

    // MARK: - Selection

    /// Whatever text is selected in whichever app is in front, if any.
    ///
    /// Read through the system-wide element rather than by copying: a real copy
    /// would overwrite the pasteboard the person is in the middle of using, and
    /// would only work in apps that implement Copy.
    static func selectedText() -> String? {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, messagingTimeout)
        guard let focused = element(system, kAXFocusedUIElementAttribute),
              let text = string(focused, kAXSelectedTextAttribute) else { return nil }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// The accessibility role of whatever holds the keyboard, for the log.
    static func focusedRole() -> String? {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, messagingTimeout)
        guard let focused = element(system, kAXFocusedUIElementAttribute) else { return nil }
        return string(focused, kAXRoleAttribute)
    }

    // MARK: - Title bar

    /// Height of everything above a window's content: the title bar, plus a
    /// unified toolbar when the app has one.
    ///
    /// The Accessibility API exposes no content rect, so the height is read off
    /// the traffic-light buttons, which macOS centers vertically in the bar —
    /// twice the distance from the top of the window to the middle of the close
    /// button is the height of the bar. That holds for a plain title bar (32pt
    /// here), for a unified toolbar (Safari, Xcode and Mail all report 52), and
    /// for apps that draw their own bar around the standard buttons (Chrome's
    /// tab strip reports 40).
    ///
    /// Apps that center the buttons in something other than the bar, or hide
    /// them entirely, fall back to the system's standard title bar height. The
    /// result is only ever a few points off, and a capture crop is set by hand
    /// against one app anyway.
    static func titleBarHeight(of window: AXUIElement) -> CGFloat {
        guard let windowFrame = frame(of: window),
              let button = element(window, kAXCloseButtonAttribute),
              let buttonFrame = frame(of: button) else { return standardTitleBarHeight }

        let height = ((buttonFrame.midY - windowFrame.minY) * 2).rounded()
        guard height > 0, height <= maximumPlausibleTitleBarHeight else {
            return standardTitleBarHeight
        }
        return height
    }

    /// Anything taller than this is a misread, not a title bar.
    private static let maximumPlausibleTitleBarHeight: CGFloat = 120

    /// What macOS gives a plain titled window on this OS version — 32pt as of
    /// macOS 26, 28pt before it. Read from AppKit rather than hard-coded.
    private static let standardTitleBarHeight: CGFloat = {
        let content = CGRect(x: 0, y: 0, width: 100, height: 100)
        let frame = NSWindow.frameRect(forContentRect: content,
                                       styleMask: [.titled, .closable, .miniaturizable, .resizable])
        return frame.height - content.height
    }()

    // MARK: - Attribute writes

    @discardableResult
    private static func set(_ element: AXUIElement, _ attribute: String, _ value: AXValue) -> Bool {
        AXUIElementSetAttributeValue(element, attribute as CFString, value) == .success
    }

    /// Moves and resizes a window to `frame` (global, top-left origin).
    ///
    /// Size is written twice on purpose: many apps clamp a resize against the
    /// screen the window currently sits on, so the first pass may be partially
    /// rejected. Sizing, then moving, then sizing again converges for apps with
    /// minimum sizes (Xcode, Terminal, Slack) and is the order Rectangle
    /// settled on. Three writes rather than four also matters: each one is a
    /// round trip, and a busy app charges about 200ms for every one of them.
    @discardableResult
    static func setFrame(_ window: AXUIElement, to frame: CGRect) -> Bool {
        var origin = frame.origin
        var size = frame.size
        guard let originValue = AXValueCreate(.cgPoint, &origin),
              let sizeValue = AXValueCreate(.cgSize, &size) else { return false }

        set(window, kAXSizeAttribute, sizeValue)
        set(window, kAXPositionAttribute, originValue)
        return set(window, kAXSizeAttribute, sizeValue)
    }
}
