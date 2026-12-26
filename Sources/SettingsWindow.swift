import Cocoa

/// Native macOS Settings & Custom Keymap Editor window for Pencil Sinhala (පැන්සල).
/// Changes take effect immediately on the next keystroke and persist to
/// ~/Library/Application Support/PencilSinhala/custom_mappings.json.
final class SettingsWindowController: NSWindowController, NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate {
    static let shared = SettingsWindowController()

    private let engine = SinhalaEngine.shared
    private let prefs = PencilPreferences.shared

    // Quick default dropdowns
    private var dPopup: NSPopUpButton!
    private var capDPopup: NSPopUpButton!
    private var tPopup: NSPopUpButton!
    private var lPopup: NSPopUpButton!
    private var eePopup: NSPopUpButton!
    private var ooPopup: NSPopUpButton!

    // Custom rule editor controls
    private var kindPopup: NSPopUpButton!
    private var keyField: NSTextField!
    private var valueField: NSTextField!
    private var signField: NSTextField!
    private var tableView: NSTableView!
    private var deleteButton: NSButton!

    // Live tester
    private var testInputField: NSTextField!
    private var testResultLabel: NSTextField!

    private var rules: [CustomRuleEntry] = []

    private let vowelAutoSignMap: [String: String] = [
        "අ": "", "ආ": "\u{0DCF}", "ඇ": "\u{0DD0}", "ඈ": "\u{0DD1}",
        "ඉ": "\u{0DD2}", "ඊ": "\u{0DD3}", "උ": "\u{0DD4}", "ඌ": "\u{0DD6}",
        "ඍ": "\u{0DD8}", "ඎ": "\u{0DF2}", "එ": "\u{0DD9}", "ඒ": "\u{0DDA}",
        "ඓ": "\u{0DDB}", "ඔ": "\u{0DDC}", "ඕ": "\u{0DDD}", "ඖ": "\u{0DDE}"
    ]

    private init() {
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 550),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        win.title = "Pencil Sinhala (පැන්සල) — Settings & Keymap Editor"
        win.isReleasedWhenClosed = false
        super.init(window: win)
        buildUI()
        refreshAll()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let win = self.window else { return }
            self.refreshAll()
            win.center()
            NSApp.activate(ignoringOtherApps: true)
            win.makeKeyAndOrderFront(nil)
            win.orderFrontRegardless()
        }
    }

    /// Pass raw English through when typing into Singlish-only fields inside our own Settings window.
    func shouldBypassIME() -> Bool {
        guard let win = window, win.isVisible, win.isKeyWindow else { return false }
        guard let editor = win.firstResponder as? NSTextView,
              let delegateField = editor.delegate as? NSTextField else {
            return false
        }
        return delegateField === keyField || delegateField === testInputField
    }

    // MARK: - UI Construction

    private func buildUI() {
        guard let content = window?.contentView else { return }
        content.wantsLayer = true

        let pad: CGFloat = 18
        let width: CGFloat = 600
        var y: CGFloat = 550 - 20

        // Title header
        y -= 24
        let titleLabel = makeLabel("Pencil Sinhala (පැන්සල) — Quick Keymap & Overrides", size: 15, weight: .bold)
        titleLabel.frame = NSRect(x: pad, y: y, width: width - pad * 2, height: 22)
        content.addSubview(titleLabel)

        y -= 18
        let subtitleLabel = makeLabel(
            "Fix any letter mapping or add word shortcuts. Changes apply live immediately.",
            size: 11.5,
            weight: .regular,
            color: .secondaryLabelColor
        )
        subtitleLabel.frame = NSRect(x: pad, y: y, width: width - pad * 2, height: 16)
        content.addSubview(subtitleLabel)

        // Section 1: Quick Letter Defaults box
        y -= 10
        let quickBoxH: CGFloat = 114
        y -= quickBoxH
        let quickBox = NSBox(frame: NSRect(x: pad, y: y, width: width - pad * 2, height: quickBoxH))
        quickBox.title = "Quick Letter Defaults (1-Click)"
        quickBox.titleFont = NSFont.systemFont(ofSize: 11.5, weight: .semibold)
        content.addSubview(quickBox)

        if let qb = quickBox.contentView {
            // Row 1: d, D, t
            dPopup = makeQuickRow(in: qb, label: "d →", items: ["ඩ (Retroflex)", "ද (Dental)"], x: 10, y: 54, w: 168, action: #selector(quickDefaultChanged(_:)))
            capDPopup = makeQuickRow(in: qb, label: "D →", items: ["ඪ (Aspirated)", "ඩ (Retroflex)", "ධ (Dental Asp.)"], x: 192, y: 54, w: 175, action: #selector(quickDefaultChanged(_:)))
            tPopup = makeQuickRow(in: qb, label: "t →", items: ["ට (Retroflex)", "ත (Dental)"], x: 382, y: 54, w: 164, action: #selector(quickDefaultChanged(_:)))

            // Row 2: l, ee, oo
            lPopup = makeQuickRow(in: qb, label: "l →", items: ["ල (Dental)", "ළ (Retroflex)"], x: 10, y: 16, w: 168, action: #selector(quickDefaultChanged(_:)))
            eePopup = makeQuickRow(in: qb, label: "ee →", items: ["ඒ / ේ", "ඊ / ී"], x: 192, y: 16, w: 175, action: #selector(quickDefaultChanged(_:)))
            ooPopup = makeQuickRow(in: qb, label: "oo →", items: ["ඕ / ෝ", "ඌ / ූ"], x: 382, y: 16, w: 164, action: #selector(quickDefaultChanged(_:)))
        }

        // Section 2: Custom Overrides box
        y -= 10
        let customBoxH: CGFloat = 248
        y -= customBoxH
        let customBox = NSBox(frame: NSRect(x: pad, y: y, width: width - pad * 2, height: customBoxH))
        customBox.title = "Custom Key & Word Overrides"
        customBox.titleFont = NSFont.systemFont(ofSize: 11.5, weight: .semibold)
        content.addSubview(customBox)

        if let cb = customBox.contentView {
            // Add bar
            kindPopup = NSPopUpButton(frame: NSRect(x: 10, y: 192, width: 108, height: 24), pullsDown: false)
            kindPopup.addItems(withTitles: CustomRuleKind.allCases.map(\.rawValue))
            kindPopup.target = self
            kindPopup.action = #selector(kindChanged(_:))
            cb.addSubview(kindPopup)

            keyField = NSTextField(frame: NSRect(x: 124, y: 193, width: 104, height: 22))
            keyField.placeholderString = "Singlish (e.g. d)"
            keyField.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
            cb.addSubview(keyField)

            let arrowLbl = makeLabel("→", size: 13, weight: .semibold)
            arrowLbl.alignment = .center
            arrowLbl.frame = NSRect(x: 230, y: 194, width: 18, height: 20)
            cb.addSubview(arrowLbl)

            valueField = NSTextField(frame: NSRect(x: 250, y: 193, width: 112, height: 22))
            valueField.placeholderString = "Sinhala (e.g. ඩ)"
            valueField.font = NSFont(name: "SinhalaSangamMN", size: 13) ?? NSFont.systemFont(ofSize: 13)
            cb.addSubview(valueField)

            signField = NSTextField(frame: NSRect(x: 368, y: 193, width: 66, height: 22))
            signField.placeholderString = "Pilla"
            signField.isHidden = true
            cb.addSubview(signField)

            let addBtn = NSButton(title: "+ Add / Update", target: self, action: #selector(addCustomRule(_:)))
            addBtn.bezelStyle = .rounded
            addBtn.frame = NSRect(x: 440, y: 190, width: 108, height: 28)
            cb.addSubview(addBtn)

            let tipLbl = makeLabel(
                "Tip: Consonant 'd → ඩ' changes da, di, du, de, do. Word 'sl → ශ්‍රී ලංකාව' replaces the exact word.",
                size: 10.5,
                weight: .regular,
                color: .secondaryLabelColor
            )
            tipLbl.frame = NSRect(x: 10, y: 169, width: 538, height: 16)
            cb.addSubview(tipLbl)

            // Table of custom rules
            let scroll = NSScrollView(frame: NSRect(x: 10, y: 40, width: 536, height: 122))
            scroll.hasVerticalScroller = true
            scroll.borderType = .bezelBorder

            tableView = NSTableView(frame: scroll.bounds)
            tableView.dataSource = self
            tableView.delegate = self
            tableView.usesAlternatingRowBackgroundColors = true
            tableView.rowHeight = 22

            let colType = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("type"))
            colType.title = "Type"
            colType.width = 95
            tableView.addTableColumn(colType)

            let colKey = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("key"))
            colKey.title = "Singlish Key / Word"
            colKey.width = 170
            tableView.addTableColumn(colKey)

            let colVal = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("value"))
            colVal.title = "Sinhala Output"
            colVal.width = 250
            tableView.addTableColumn(colVal)

            scroll.documentView = tableView
            cb.addSubview(scroll)

            deleteButton = NSButton(title: "Delete Selected", target: self, action: #selector(deleteSelectedRule(_:)))
            deleteButton.bezelStyle = .rounded
            deleteButton.isEnabled = false
            deleteButton.frame = NSRect(x: 10, y: 6, width: 124, height: 26)
            cb.addSubview(deleteButton)

            let openJsonBtn = NSButton(title: "Edit JSON File…", target: self, action: #selector(openJsonFile(_:)))
            openJsonBtn.bezelStyle = .rounded
            openJsonBtn.frame = NSRect(x: 224, y: 6, width: 122, height: 26)
            cb.addSubview(openJsonBtn)

            let reloadBtn = NSButton(title: "Reload", target: self, action: #selector(reloadFromDisk(_:)))
            reloadBtn.bezelStyle = .rounded
            reloadBtn.frame = NSRect(x: 352, y: 6, width: 74, height: 26)
            cb.addSubview(reloadBtn)

            let resetBtn = NSButton(title: "Reset Defaults", target: self, action: #selector(resetDefaults(_:)))
            resetBtn.bezelStyle = .rounded
            resetBtn.frame = NSRect(x: 432, y: 6, width: 114, height: 26)
            cb.addSubview(resetBtn)
        }

        // Section 3: Live Test Box
        y -= 10
        let testBoxH: CGFloat = 76
        y -= testBoxH
        let testBox = NSBox(frame: NSRect(x: pad, y: y, width: width - pad * 2, height: testBoxH))
        testBox.title = "Live Preview Tester"
        testBox.titleFont = NSFont.systemFont(ofSize: 11.5, weight: .semibold)
        content.addSubview(testBox)

        if let tb = testBox.contentView {
            let lbl = makeLabel("Type Singlish:", size: 12, weight: .medium)
            lbl.frame = NSRect(x: 10, y: 20, width: 88, height: 18)
            tb.addSubview(lbl)

            testInputField = NSTextField(frame: NSRect(x: 102, y: 18, width: 150, height: 22))
            testInputField.placeholderString = "e.g. da, dha, podi"
            testInputField.stringValue = "da"
            testInputField.delegate = self
            tb.addSubview(testInputField)

            testResultLabel = makeLabel("", size: 14, weight: .medium)
            testResultLabel.font = NSFont(name: "SinhalaSangamMN", size: 14) ?? NSFont.systemFont(ofSize: 14)
            testResultLabel.frame = NSRect(x: 264, y: 17, width: 282, height: 24)
            tb.addSubview(testResultLabel)
        }
    }

    private func makeLabel(
        _ text: String,
        size: CGFloat,
        weight: NSFont.Weight,
        color: NSColor = .labelColor
    ) -> NSTextField {
        let lbl = NSTextField(labelWithString: text)
        lbl.font = NSFont.systemFont(ofSize: size, weight: weight)
        lbl.textColor = color
        return lbl
    }

    private func makeQuickRow(
        in parent: NSView,
        label: String,
        items: [String],
        x: CGFloat,
        y: CGFloat,
        w: CGFloat,
        action: Selector
    ) -> NSPopUpButton {
        let lbl = makeLabel(label, size: 12, weight: .semibold)
        lbl.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .semibold)
        lbl.frame = NSRect(x: x, y: y + 3, width: 34, height: 18)
        parent.addSubview(lbl)

        let popup = NSPopUpButton(frame: NSRect(x: x + 36, y: y, width: w - 36, height: 24), pullsDown: false)
        popup.addItems(withTitles: items)
        popup.target = self
        popup.action = action
        parent.addSubview(popup)
        return popup
    }

    // MARK: - State Sync

    private func refreshAll() {
        engine.reloadCustomMappingsIfChanged()

        // Sync quick dropdowns
        let dVal = engine.currentConsonantValue(for: "d")
        dPopup.selectItem(at: dVal == "ද" ? 1 : 0)

        let capDVal = engine.currentConsonantValue(for: "D")
        if capDVal == "ඩ" { capDPopup.selectItem(at: 1) }
        else if capDVal == "ධ" { capDPopup.selectItem(at: 2) }
        else { capDPopup.selectItem(at: 0) }

        let tVal = engine.currentConsonantValue(for: "t")
        tPopup.selectItem(at: tVal == "ත" ? 1 : 0)

        let lVal = engine.currentConsonantValue(for: "l")
        lPopup.selectItem(at: lVal == "ළ" ? 1 : 0)

        let eeVal = engine.currentVowelValue(for: "ee")
        eePopup.selectItem(at: eeVal == "ඊ" ? 1 : 0)

        let ooVal = engine.currentVowelValue(for: "oo")
        ooPopup.selectItem(at: ooVal == "ඌ" ? 1 : 0)

        rules = engine.allCustomRuleEntries()
        tableView.reloadData()
        deleteButton.isEnabled = tableView.selectedRow >= 0 && tableView.selectedRow < rules.count
        updateLivePreview()
    }

    private func updateLivePreview() {
        let raw = testInputField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else {
            testResultLabel.stringValue = ""
            return
        }
        let cands = engine.getCandidates(raw, maxCandidates: 4)
        let formatted = cands.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "   ")
        testResultLabel.stringValue = "→  \(formatted)"
    }

    // MARK: - Actions

    @objc private func quickDefaultChanged(_ sender: NSPopUpButton) {
        if sender === dPopup {
            engine.setConsonantOverride(key: "d", value: sender.indexOfSelectedItem == 1 ? "ද" : "ඩ")
        } else if sender === capDPopup {
            let vals = ["ඪ", "ඩ", "ධ"]
            engine.setConsonantOverride(key: "D", value: vals[sender.indexOfSelectedItem])
        } else if sender === tPopup {
            engine.setConsonantOverride(key: "t", value: sender.indexOfSelectedItem == 1 ? "ත" : "ට")
        } else if sender === lPopup {
            engine.setConsonantOverride(key: "l", value: sender.indexOfSelectedItem == 1 ? "ළ" : "ල")
        } else if sender === eePopup {
            if sender.indexOfSelectedItem == 1 {
                engine.setVowelOverride(key: "ee", independent: "ඊ", sign: "\u{0DD3}")
            } else {
                engine.setVowelOverride(key: "ee", independent: "ඒ", sign: "\u{0DDA}")
            }
        } else if sender === ooPopup {
            if sender.indexOfSelectedItem == 1 {
                engine.setVowelOverride(key: "oo", independent: "ඌ", sign: "\u{0DD6}")
            } else {
                engine.setVowelOverride(key: "oo", independent: "ඕ", sign: "\u{0DDD}")
            }
        }
        refreshAll()
    }

    @objc private func kindChanged(_ sender: NSPopUpButton) {
        let kind = CustomRuleKind.allCases[sender.indexOfSelectedItem]
        signField.isHidden = (kind != .vowel)
        switch kind {
        case .consonant:
            keyField.placeholderString = "Singlish (e.g. d)"
            valueField.placeholderString = "Sinhala (e.g. ඩ)"
        case .vowel:
            keyField.placeholderString = "Singlish (e.g. ee)"
            valueField.placeholderString = "Swara (e.g. ඊ)"
        case .word:
            keyField.placeholderString = "Word (e.g. sl)"
            valueField.placeholderString = "Output (e.g. ශ්‍රී ලංකාව)"
        }
    }

    @objc private func addCustomRule(_ sender: Any?) {
        let key = keyField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let val = valueField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty, !val.isEmpty else {
            NSSound.beep()
            return
        }

        let kind = CustomRuleKind.allCases[kindPopup.indexOfSelectedItem]
        switch kind {
        case .consonant:
            engine.setConsonantOverride(key: key, value: val)
        case .vowel:
            let manualSign = signField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            let sign = manualSign.isEmpty ? (vowelAutoSignMap[val] ?? val) : manualSign
            engine.setVowelOverride(key: key, independent: val, sign: sign)
        case .word:
            engine.setWordOverride(key: key, value: val)
        }

        keyField.stringValue = ""
        valueField.stringValue = ""
        signField.stringValue = ""
        refreshAll()
    }

    @objc private func deleteSelectedRule(_ sender: Any?) {
        let row = tableView.selectedRow
        guard row >= 0 && row < rules.count else { return }
        let entry = rules[row]
        switch entry.kind {
        case .consonant: engine.removeConsonantOverride(key: entry.key)
        case .vowel: engine.removeVowelOverride(key: entry.key)
        case .word: engine.removeWordOverride(key: entry.key)
        }
        refreshAll()
    }

    @objc private func openJsonFile(_ sender: Any?) {
        engine.ensureCustomMappingsFileExists()
        NSWorkspace.shared.open(engine.customMappingsURL)
    }

    @objc private func reloadFromDisk(_ sender: Any?) {
        refreshAll()
    }

    @objc private func resetDefaults(_ sender: Any?) {
        engine.resetCustomMappings()
        refreshAll()
    }

    // MARK: - NSTextFieldDelegate (Live Tester)

    func controlTextDidChange(_ obj: Notification) {
        if let field = obj.object as? NSTextField, field === testInputField {
            updateLivePreview()
        }
    }

    // MARK: - NSTableViewDataSource & Delegate

    func numberOfRows(in tableView: NSTableView) -> Int {
        rules.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard row < rules.count, let colId = tableColumn?.identifier else { return nil }
        let entry = rules[row]
        let cellId = NSUserInterfaceItemIdentifier("cell_\(colId.rawValue)")
        let cell = (tableView.makeView(withIdentifier: cellId, owner: self) as? NSTextField) ?? {
            let tf = NSTextField(labelWithString: "")
            tf.identifier = cellId
            tf.lineBreakMode = .byTruncatingTail
            return tf
        }()

        switch colId.rawValue {
        case "type":
            cell.stringValue = entry.kind.rawValue
            cell.font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
            cell.textColor = .secondaryLabelColor
        case "key":
            cell.stringValue = entry.key
            cell.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .semibold)
            cell.textColor = .labelColor
        case "value":
            if entry.kind == .vowel && !entry.secondaryValue.isEmpty {
                cell.stringValue = "\(entry.value)  (sign: \(entry.secondaryValue))"
            } else {
                cell.stringValue = entry.value
            }
            cell.font = NSFont(name: "SinhalaSangamMN", size: 13) ?? NSFont.systemFont(ofSize: 13)
            cell.textColor = .labelColor
        default:
            break
        }
        return cell
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        deleteButton.isEnabled = tableView.selectedRow >= 0 && tableView.selectedRow < rules.count
    }
}
