import Cocoa
import InputMethodKit

/// Native macOS IMKit Input Controller for Pencil Sinhala (පැන්සල).
/// Exposed to Objective-C runtime as `PencilSinhalaController` (matching Info.plist).
@objc(PencilSinhalaController)
final class PencilSinhalaController: IMKInputController {
    private let engine = SinhalaEngine.shared
    private let prefs = PencilPreferences.shared
    private let panel = CandidatePanel.shared

    private var buffer: String = ""
    private var candidates: [String] = []
    private var selectedIndex: Int = 0
    private weak var currentClient: AnyObject?

    private static var keymapWindow: NSWindow?

    // MARK: - IMKInputController Lifecycle

    override func activateServer(_ sender: Any!) {
        super.activateServer(sender)
        currentClient = sender as AnyObject?
        panel.onSelectCandidate = { [weak self] idx in
            guard let self = self, let client = self.currentClient else { return }
            self.selectedIndex = idx
            self.commitSelected(trailing: " ", client: client)
        }
    }

    override func deactivateServer(_ sender: Any!) {
        commitComposition(sender)
        panel.hide()
        super.deactivateServer(sender)
    }

    override func commitComposition(_ sender: Any!) {
        guard !buffer.isEmpty else {
            panel.hide()
            return
        }
        guard let target: Any = sender ?? currentClient else {
            resetState()
            return
        }
        commitSelected(trailing: "", client: target)
    }

    // MARK: - Key Event Handling

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let event = event, event.type == .keyDown else {
            return false
        }

        currentClient = sender as AnyObject?

        // Let raw English pass through when typing into Singlish-key / tester fields inside our own Settings window
        if SettingsWindowController.shared.shouldBypassIME() {
            return false
        }

        // Let Command, Control, and Option shortcuts pass directly to macOS / host app
        let mods = event.modifierFlags.intersection([.command, .control, .option])
        if !mods.isEmpty {
            if !buffer.isEmpty {
                commitSelected(trailing: "", client: sender)
            }
            return false
        }

        let keyCode = event.keyCode
        let chars = event.characters ?? ""

        // 1. Singlish letter or backslash escape
        if chars.count == 1, let ch = chars.first, isSinglishChar(ch) {
            buffer.append(ch)
            recomputeAndDisplay(client: sender)
            return true
        }

        // If nothing is currently being composed, let macOS / app handle all other keys natively
        guard !buffer.isEmpty else {
            return false
        }

        // 2. Backspace (keyCode 51)
        if keyCode == 51 {
            buffer.removeLast()
            if buffer.isEmpty {
                clearMarkedText(client: sender)
                resetState()
            } else {
                recomputeAndDisplay(client: sender)
            }
            return true
        }

        // 3. Space (keyCode 49):
        //    - Shift + Space -> commit raw English word + space (no keyboard switching!)
        //    - Space         -> commit selected Sinhala candidate + space
        if keyCode == 49 {
            if event.modifierFlags.contains(.shift) {
                commitRawEnglish(trailing: " ", client: sender)
            } else {
                commitSelected(trailing: " ", client: sender)
            }
            return true
        }

        // 4. Return / Enter (keyCode 36 / 76):
        //    - Shift + Enter -> commit raw English word
        //    - Enter         -> commit selected Sinhala candidate
        if keyCode == 36 || keyCode == 76 {
            if event.modifierFlags.contains(.shift) {
                commitRawEnglish(trailing: "", client: sender)
            } else {
                commitSelected(trailing: "", client: sender)
            }
            return true
        }

        // 5. Escape (keyCode 53) -> keep raw English word as typed!
        if keyCode == 53 {
            commitRawEnglish(trailing: "", client: sender)
            return true
        }

        // 6. Navigate candidates: Down (125), Right (124), Tab (48)
        if keyCode == 125 || keyCode == 124 || keyCode == 48 {
            if candidates.count > 1 {
                selectedIndex = (selectedIndex + 1) % candidates.count
                updateMarkedAndPanel(client: sender)
            }
            return true
        }

        // 7. Navigate candidates backwards: Up (126), Left (123)
        if keyCode == 126 || keyCode == 123 {
            if candidates.count > 1 {
                selectedIndex = (selectedIndex - 1 + candidates.count) % candidates.count
                updateMarkedAndPanel(client: sender)
            }
            return true
        }

        // 8. Number keys 1-6 select that numbered candidate immediately
        if chars.count == 1, let digit = Int(chars), digit >= 1, digit <= candidates.count {
            selectedIndex = digit - 1
            commitSelected(trailing: " ", client: sender)
            return true
        }

        // 9. Punctuation commits the Sinhala word + punctuation mark
        if chars.count == 1, let ch = chars.first, ".,?!;:)\"'".contains(ch) {
            commitSelected(trailing: String(ch), client: sender)
            return true
        }

        // Any other key (e.g. Home/End/PageUp/etc.): commit current word and pass key through
        commitSelected(trailing: "", client: sender)
        return false
    }

    // MARK: - Helpers

    private func isSinglishChar(_ ch: Character) -> Bool {
        guard let ascii = ch.asciiValue else { return false }
        return (ascii >= 65 && ascii <= 90) || (ascii >= 97 && ascii <= 122) || ch == "\\"
    }

    private func formatOutput(_ unicode: String) -> String {
        switch prefs.outputMode {
        case .unicode:
            return unicode
        case .fm:
            return FMConverter.unicodeToFM(unicode)
        }
    }

    private func recomputeAndDisplay(client sender: Any!) {
        candidates = engine.getCandidates(buffer, maxCandidates: 6)
        selectedIndex = 0
        updateMarkedAndPanel(client: sender)
    }

    private func updateMarkedAndPanel(client sender: Any!) {
        guard let textClient = sender as? IMKTextInput else { return }

        let inlineDisplay: String
        if prefs.inlineMode == .liveSinhala, selectedIndex < candidates.count {
            inlineDisplay = formatOutput(candidates[selectedIndex])
        } else {
            inlineDisplay = buffer
        }

        let attrs: [NSAttributedString.Key: Any] = [
            .underlineStyle: NSUnderlineStyle.single.rawValue,
            .markedClauseSegment: 0
        ]
        let attrStr = NSAttributedString(string: inlineDisplay, attributes: attrs)
        let len = (inlineDisplay as NSString).length

        textClient.setMarkedText(
            attrStr,
            selectionRange: NSRange(location: len, length: 0),
            replacementRange: NSRange(location: NSNotFound, length: 0)
        )

        var lineRect = NSRect.zero
        _ = textClient.attributes(forCharacterIndex: 0, lineHeightRectangle: &lineRect)

        panel.update(
            token: buffer,
            candidates: candidates,
            selectedIndex: selectedIndex,
            outputMode: prefs.outputMode,
            caretRect: lineRect
        )
    }

    private func clearMarkedText(client sender: Any!) {
        guard let textClient = sender as? IMKTextInput else { return }
        textClient.setMarkedText(
            "",
            selectionRange: NSRange(location: 0, length: 0),
            replacementRange: NSRange(location: NSNotFound, length: 0)
        )
    }

    private func commitSelected(trailing: String, client sender: Any!) {
        defer { resetState() }
        guard let textClient = sender as? IMKTextInput else { return }

        let chosenUnicode = (selectedIndex < candidates.count)
            ? candidates[selectedIndex]
            : engine.transliterateWord(buffer)

        if selectedIndex > 0 {
            engine.learnWord(singlish: buffer, sinhala: chosenUnicode)
        }

        let output = formatOutput(chosenUnicode) + trailing
        textClient.insertText(output, replacementRange: NSRange(location: NSNotFound, length: 0))
    }

    private func commitRawEnglish(trailing: String, client sender: Any!) {
        defer { resetState() }
        guard let textClient = sender as? IMKTextInput else { return }
        textClient.insertText(buffer + trailing, replacementRange: NSRange(location: NSNotFound, length: 0))
    }

    private func resetState() {
        buffer = ""
        candidates = []
        selectedIndex = 0
        panel.hide()
    }

    // MARK: - macOS Input Menu (Menu Bar Dropdown)

    override func menu() -> NSMenu! {
        let m = NSMenu(title: "Pencil Sinhala")

        let unicodeItem = NSMenuItem(
            title: "Unicode Mode (Web, Google Docs, Notes)",
            action: #selector(selectUnicodeMode(_:)),
            keyEquivalent: ""
        )
        unicodeItem.target = self
        unicodeItem.state = prefs.outputMode == .unicode ? .on : .off
        m.addItem(unicodeItem)

        let fmItem = NSMenuItem(
            title: "FM Abhaya Mode (Office / Photoshop)",
            action: #selector(selectFMMode(_:)),
            keyEquivalent: ""
        )
        fmItem.target = self
        fmItem.state = prefs.outputMode == .fm ? .on : .off
        m.addItem(fmItem)

        m.addItem(.separator())

        let classicItem = NSMenuItem(
            title: "Inline Style: Classic Pencil (Singlish → Space)",
            action: #selector(selectClassicInline(_:)),
            keyEquivalent: ""
        )
        classicItem.target = self
        classicItem.state = prefs.inlineMode == .singlish ? .on : .off
        m.addItem(classicItem)

        let liveItem = NSMenuItem(
            title: "Inline Style: Live Sinhala Preview",
            action: #selector(selectLiveInline(_:)),
            keyEquivalent: ""
        )
        liveItem.target = self
        liveItem.state = prefs.inlineMode == .liveSinhala ? .on : .off
        m.addItem(liveItem)

        m.addItem(.separator())

        let settingsItem = NSMenuItem(
            title: "Settings & Custom Mappings…",
            action: #selector(openSettingsWindow(_:)),
            keyEquivalent: ""
        )
        settingsItem.target = self
        m.addItem(settingsItem)

        let helpItem = NSMenuItem(
            title: "Singlish Keymap Cheat Sheet…",
            action: #selector(openKeymapSheet(_:)),
            keyEquivalent: ""
        )
        helpItem.target = self
        m.addItem(helpItem)

        let clearItem = NSMenuItem(
            title: "Reset Learned Words (\(engine.learnedWordCount))",
            action: #selector(clearLearned(_:)),
            keyEquivalent: ""
        )
        clearItem.target = self
        clearItem.isEnabled = engine.learnedWordCount > 0
        m.addItem(clearItem)

        return m
    }

    @objc private func selectUnicodeMode(_ sender: Any?) {
        prefs.outputMode = .unicode
    }

    @objc private func selectFMMode(_ sender: Any?) {
        prefs.outputMode = .fm
    }

    @objc private func selectClassicInline(_ sender: Any?) {
        prefs.inlineMode = .singlish
    }

    @objc private func selectLiveInline(_ sender: Any?) {
        prefs.inlineMode = .liveSinhala
    }

    @objc private func openSettingsWindow(_ sender: Any?) {
        SettingsWindowController.shared.show()
    }

    @objc override func showPreferences(_ sender: Any!) {
        SettingsWindowController.shared.show()
    }

    @objc private func clearLearned(_ sender: Any?) {
        engine.clearLearnedWords()
    }

    @objc private func openKeymapSheet(_ sender: Any?) {
        if let existing = Self.keymapWindow {
            NSApp.activate(ignoringOtherApps: true)
            existing.makeKeyAndOrderFront(nil)
            existing.orderFrontRegardless()
            return
        }

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 420),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        win.title = "Pencil Sinhala (පැන්සල) — Singlish Keymap"
        win.center()
        win.isReleasedWhenClosed = false

        let scroll = NSScrollView(frame: win.contentView!.bounds)
        scroll.autoresizingMask = [.width, .height]
        scroll.hasVerticalScroller = true

        let textView = NSTextView(frame: scroll.bounds)
        textView.isEditable = false
        textView.isSelectable = true
        textView.textContainerInset = NSSize(width: 16, height: 16)
        textView.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        textView.string = """
        Pencil Sinhala (පැන්සල) — Native macOS Input Method
        ====================================================

        CONTROLS
        • Space / Enter    Commit Sinhala word
        • Shift + Space    Commit raw English word + space (no switching!)
        • Shift + Enter / Esc  Commit raw English word
        • ↑ / ↓ / Tab      Cycle alternate Sinhala suggestions
        • 1 – 6            Pick numbered suggestion (last item = English, learns it!)
        • Ctrl + Space / 🌐 Switch between English (ABC) & Pencil Sinhala

        VOWELS (ස්වර)
        a = අ     aa / A = ආ    ae / q = ඇ    aae / Q = ඈ
        i = ඉ     ii / I = ඊ    u = උ         uu / U = ඌ
        e = එ     ee / E = ඒ    ai = ඓ        o = ඔ
        oo / O = ඕ              au / ou = ඖ   R / \\r = ඍ

        CONSONANTS (ව්‍යංජන)
        k = ක   kh/K = ඛ   g = ග   gh/G = ඝ   ng/nng = ඟ
        c/ch = ච  chh/C = ඡ  j = ජ  jh/J = ඣ  kn/gn = ඤ / ඥ
        t = ට   T = ඨ      d = ඩ   D = ඪ      N = ණ   nnd = ඬ
        th = ත  Th = ථ     dh = ද  Dh = ධ     n = න   nndh = ඳ
        p = ප   ph/P = ඵ   b = බ   bh/B = භ   m = ම   mb/nmb = ඹ
        y = ය   r = ර      l = ල   L = ළ      w/v = ව
        sh = ශ  Sh/S = ෂ   s = ස   h = හ      f = ෆ

        CONJUNCTS & SIGNS
        pra / kra  → ප්‍ර / ක්‍ර (Rakaransaya)
        kya / dya  → ක්‍ය / ද්‍ය (Yansaya)
        shrii      → ශ්‍රී
        x / \\n     → ං (Anusvaraya)
        H / \\h     → ඃ (Visargaya)
        """

        scroll.documentView = textView
        win.contentView?.addSubview(scroll)
        Self.keymapWindow = win
        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
        win.orderFrontRegardless()
    }
}
