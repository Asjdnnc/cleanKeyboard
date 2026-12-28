import Cocoa
import ApplicationServices

let green = NSColor(red: 0.2, green: 1.0, blue: 0.4, alpha: 1)
let dim = NSColor(red: 0.2, green: 1.0, blue: 0.4, alpha: 0.45)
let red = NSColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 1)
let bgColor = NSColor(red: 0.04, green: 0.06, blue: 0.05, alpha: 1)
func mono(_ s: CGFloat, _ w: NSFont.Weight = .regular) -> NSFont { .monospacedSystemFont(ofSize: s, weight: w) }

// MARK: keyboard view
struct Key { let label: String; let code: Int; let w: CGFloat }
func K(_ l: String, _ c: Int, _ w: CGFloat = 1) -> Key { Key(label: l, code: c, w: w) }
let keyRows: [[Key]] = [
    [K("esc",53,1.5)] + zip(["F1","F2","F3","F4","F5","F6","F7","F8","F9","F10","F11","F12"],[122,120,99,118,96,97,98,100,101,109,103,111]).map { K($0,$1) },
    zip(["`","1","2","3","4","5","6","7","8","9","0","-","="],[50,18,19,20,21,23,22,26,28,25,29,27,24]).map { K($0,$1) } + [K("del",51,1.6)],
    [K("tab",48,1.6)] + zip(["Q","W","E","R","T","Y","U","I","O","P","[","]","\\"],[12,13,14,15,17,16,32,34,31,35,33,30,42]).map { K($0,$1) },
    [K("caps",57,1.9)] + zip(["A","S","D","F","G","H","J","K","L",";","'"],[0,1,2,3,5,4,38,40,37,41,39]).map { K($0,$1) } + [K("return",36,2.1)],
    [K("shift",56,2.4)] + zip(["Z","X","C","V","B","N","M",",",".","/"],[6,7,8,9,11,45,46,43,47,44]).map { K($0,$1) } + [K("shift",60,2.4)],
    [K("fn",63),K("ctrl",59),K("opt",58),K("cmd",55,1.3),K("",49,5.4),K("cmd",54,1.3),K("opt",61),K("←",123),K("↓",125),K("→",124)]
]

final class KeyboardView: NSView {
    var locked = false { didSet { needsDisplay = true } }
    var lit: [Int: Date] = [:]
    var timer: Timer?
    func flash(_ code: Int) {
        lit[code] = Date()
        needsDisplay = true
        if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
                guard let s = self else { return }
                s.lit = s.lit.filter { Date().timeIntervalSince($0.value) < 0.3 }
                s.needsDisplay = true
                if s.lit.isEmpty { s.timer?.invalidate(); s.timer = nil }
            }
        }
    }
    override func draw(_ r: NSRect) {
        let accent = locked ? red : green
        let body = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 8, yRadius: 8)
        accent.withAlphaComponent(0.5).setStroke(); body.lineWidth = 1.5; body.stroke()
        let pad: CGFloat = 12, gap: CGFloat = 4
        let rows = keyRows.count
        let kh = (bounds.height - 2*pad - CGFloat(rows-1)*gap) / CGFloat(rows)
        for (ri, row) in keyRows.enumerated() {
            let units = row.reduce(0) { $0 + $1.w }
            let unit = (bounds.width - 2*pad - CGFloat(row.count-1)*gap) / units
            var x = pad
            let y = bounds.height - pad - kh - CGFloat(ri)*(kh+gap)
            for k in row {
                let rect = NSRect(x: x, y: y, width: unit*k.w, height: kh)
                x += rect.width + gap
                let p = NSBezierPath(roundedRect: rect, xRadius: 4, yRadius: 4)
                let hit = lit[k.code].map { Date().timeIntervalSince($0) < 0.3 } ?? false
                if hit { red.withAlphaComponent(0.85).setFill() } else { accent.withAlphaComponent(0.10).setFill() }
                p.fill()
                accent.withAlphaComponent(locked ? 0.55 : 0.8).setStroke(); p.lineWidth = 1; p.stroke()
                let a: [NSAttributedString.Key: Any] = [.font: mono(10, .medium), .foregroundColor: hit ? NSColor.black : accent]
                let sz = k.label.size(withAttributes: a)
                k.label.draw(at: NSPoint(x: rect.midX - sz.width/2, y: rect.midY - sz.height/2), withAttributes: a)
            }
        }
    }
}

// MARK: event tap
private var tapRef: CFMachPort?
private var locked = false
private var keyView: KeyboardView?
private let callback: CGEventTapCallBack = { _, type, event, _ in
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let t = tapRef { CGEvent.tapEnable(tap: t, enable: true) }
        return Unmanaged.passUnretained(event)
    }
    if locked {
        // Emergency unlock: control + option + command + K
        let need: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand]
        if type == .keyDown, event.getIntegerValueField(.keyboardEventKeycode) == 40,
           event.flags.isSuperset(of: need) {
            locked = false
            DispatchQueue.main.async { delegate.unlock(emergency: true) }
            return nil
        }
        if type == .keyDown || type == .flagsChanged {
            keyView?.flash(Int(event.getIntegerValueField(.keyboardEventKeycode)))
        }
        return nil
    }
    return Unmanaged.passUnretained(event)
}

// MARK: app
final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var button: NSButton!
    var log: NSTextView!
    var kv = KeyboardView()
    var isOn = false

    func applicationDidFinishLaunching(_ n: Notification) {
        keyView = kv
        NSApp.applicationIconImage = NSImage(named: "AppIcon") ?? NSApp.applicationIconImage

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 780, height: 560),
                          styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        window.title = "cleankeyboard — zsh — 80×24"
        window.appearance = NSAppearance(named: .darkAqua)
        window.titlebarAppearsTransparent = true
        window.backgroundColor = bgColor
        window.isMovableByWindowBackground = true
        window.center()
        let cv = window.contentView!

        func label(_ s: String, _ c: NSColor, _ size: CGFloat = 13, _ w: NSFont.Weight = .regular) -> NSTextField {
            let t = NSTextField(labelWithString: s); t.font = mono(size, w); t.textColor = c; return t
        }
        let banner = label("┌─[ CLEANKEYBOARD v1.0 ]──────────────────────┐\n│  lock your keys. wipe your board. unlock.   │\n└─────────────────────────────────────────────┘", green, 13, .bold)
        let cmd = label("adi@mac ~ % ./cleankeyboard --lock", green, 13)

        kv.translatesAutoresizingMaskIntoConstraints = false
        kv.heightAnchor.constraint(equalToConstant: 250).isActive = true

        button = NSButton(title: "", target: self, action: #selector(flipped))
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = 6
        button.layer?.borderWidth = 1.5
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true

        let scroll = NSScrollView()
        scroll.hasVerticalScroller = false
        scroll.drawsBackground = false
        log = NSTextView()
        log.isEditable = false
        log.drawsBackground = false
        log.font = mono(12)
        log.textColor = dim
        scroll.documentView = log
        scroll.heightAnchor.constraint(equalToConstant: 110).isActive = true

        let stack = NSStackView(views: [banner, cmd, kv, button, scroll])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        cv.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: cv.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: cv.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: cv.topAnchor, constant: 36),
            kv.widthAnchor.constraint(equalTo: stack.widthAnchor),
            button.widthAnchor.constraint(equalTo: stack.widthAnchor),
            scroll.widthAnchor.constraint(equalTo: stack.widthAnchor)
        ])
        refresh()
        println("[ok] ready. keyboard is ENABLED.")
        println("[info] emergency unlock shortcut: ⌃ ⌥ ⌘ K")
        println(AXIsProcessTrusted() ? "[ok] accessibility permission granted." : "[warn] accessibility permission missing — grant it in System Settings.")
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        // Ask for permission only after our window is up, so the system dialog appears in front of it.
        if !AXIsProcessTrusted() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
            }
        }
    }

    func println(_ s: String) {
        log.textStorage?.append(NSAttributedString(string: s + "\n", attributes: [.font: mono(12), .foregroundColor: s.hasPrefix("[warn]") || s.hasPrefix("[err]") ? red : dim]))
        log.scrollToEndOfDocument(nil)
    }

    func refresh() {
        let c = isOn ? red : green
        button.layer?.borderColor = c.cgColor
        button.layer?.backgroundColor = c.withAlphaComponent(0.12).cgColor
        button.attributedTitle = NSAttributedString(
            string: isOn ? "[ ● LOCKED ]  keyboard disabled — click to unlock" : "[ ○ UNLOCKED ]  keyboard enabled — click to lock",
            attributes: [.font: mono(14, .bold), .foregroundColor: c])
        kv.locked = isOn
    }

    @objc func flipped() { isOn ? unlock() : lock() }

    func lock() {
        guard AXIsProcessTrusted() else {
            println("[err] no accessibility permission. enable CleanKeyboard in System Settings → Privacy & Security.")
            return
        }
        let mask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
            | (1 << CGEventType.flagsChanged.rawValue) | (1 << 14)
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                          eventsOfInterest: CGEventMask(mask), callback: callback, userInfo: nil) else {
            println("[err] could not start keyboard event tap."); return
        }
        tapRef = tap
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0), .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        locked = true; isOn = true
        println("[lock] keyboard disabled. safe to clean. keypresses will light up red.")
        println("[hint] emergency unlock: press ⌃ ⌥ ⌘ K together.")
        refresh()
    }

    func unlock(emergency: Bool = false) {
        locked = false; isOn = false
        if let t = tapRef { CGEvent.tapEnable(tap: t, enable: false); CFMachPortInvalidate(t) }
        tapRef = nil
        println(emergency ? "[unlock] emergency shortcut ⌃⌥⌘K used. keyboard enabled." : "[unlock] keyboard enabled.")
        refresh()
    }

    func applicationWillTerminate(_ n: Notification) { unlock() }
    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
