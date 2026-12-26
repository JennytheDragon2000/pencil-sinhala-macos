import Cocoa

/// Non-activating floating Pencil Sinhala candidate popup positioned near the text caret.
final class CandidatePanel {
    static let shared = CandidatePanel()

    var onSelectCandidate: ((Int) -> Void)?

    private let panel: NSPanel
    private let contentView: CandidateContentView

    private init() {
        let initialRect = NSRect(x: 0, y: 0, width: 260, height: 84)
        panel = NonActivatingPanel(
            contentRect: initialRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.popUpMenuWindow)) + 2)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]

        contentView = CandidateContentView(frame: initialRect)
        contentView.onCandidateClick = { [weak self] idx in
            self?.onSelectCandidate?(idx)
        }
        panel.contentView = contentView
    }

    func update(
        token: String,
        candidates: [String],
        selectedIndex: Int,
        outputMode: OutputMode,
        caretRect: NSRect
    ) {
        guard !token.isEmpty, !candidates.isEmpty else {
            hide()
            return
        }

        let neededSize = contentView.configure(
            token: token,
            candidates: candidates,
            selectedIndex: selectedIndex,
            outputMode: outputMode
        )

        let targetOrigin = computeOrigin(for: neededSize, caretRect: caretRect)
        panel.setFrame(NSRect(origin: targetOrigin, size: neededSize), display: true)
        if !panel.isVisible {
            panel.orderFrontRegardless()
        }
    }

    func hide() {
        if panel.isVisible {
            panel.orderOut(nil)
        }
    }

    private func computeOrigin(for size: NSSize, caretRect: NSRect) -> NSPoint {
        // Fallback near mouse if client returned an empty rect (0,0,0,0)
        var anchor = caretRect
        if anchor.origin == .zero && anchor.size == .zero {
            let mouse = NSEvent.mouseLocation
            anchor = NSRect(x: mouse.x, y: mouse.y - 24, width: 1, height: 20)
        }

        let screen = NSScreen.screens.first(where: { $0.frame.contains(anchor.origin) })
            ?? NSScreen.main
            ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        let margin: CGFloat = 8
        var x = anchor.minX
        var y = anchor.minY - size.height - 6 // Below the text line in Cocoa bottom-left coords

        // Flip above the text line if near bottom of screen
        if y < visible.minY + margin {
            y = anchor.maxY + 6
        }
        // Clamp vertically
        if y + size.height > visible.maxY - margin {
            y = visible.maxY - size.height - margin
        }
        // Clamp horizontally
        if x + size.width > visible.maxX - margin {
            x = visible.maxX - size.width - margin
        }
        if x < visible.minX + margin {
            x = visible.minX + margin
        }

        return NSPoint(x: round(x), y: round(y))
    }
}

private final class NonActivatingPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

private final class CandidateContentView: NSView {
    var onCandidateClick: ((Int) -> Void)?

    private var token: String = ""
    private var candidates: [String] = []
    private var selectedIndex: Int = 0
    private var outputMode: OutputMode = .unicode

    private var candidateRects: [NSRect] = []
    private var hoveredIndex: Int? = nil

    private let headerHeight: CGFloat = 26
    private let footerHeight: CGFloat = 20
    private let candRowHeight: CGFloat = 34
    private let horizontalPad: CGFloat = 10
    private let pillGap: CGFloat = 6

    private let headerFont = NSFont.systemFont(ofSize: 11, weight: .semibold)
    private let tokenFont = NSFont.monospacedSystemFont(ofSize: 11.5, weight: .medium)
    private let numFont = NSFont.systemFont(ofSize: 10, weight: .bold)
    private let sinhalaFont = NSFont(name: "SinhalaSangamMN", size: 15)
        ?? NSFont.systemFont(ofSize: 15, weight: .regular)
    private let footerFont = NSFont.systemFont(ofSize: 10, weight: .regular)

    override var isFlipped: Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas { removeTrackingArea(area) }
        addTrackingArea(
            NSTrackingArea(
                rect: bounds,
                options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                owner: self,
                userInfo: nil
            )
        )
    }

    func configure(
        token: String,
        candidates: [String],
        selectedIndex: Int,
        outputMode: OutputMode
    ) -> NSSize {
        self.token = token
        self.candidates = candidates
        self.selectedIndex = selectedIndex
        self.outputMode = outputMode
        self.hoveredIndex = nil

        // Layout candidate pills horizontally
        var x = horizontalPad
        let y = headerHeight + 5
        let pillHeight: CGFloat = 26
        var rects: [NSRect] = []

        for (idx, cand) in candidates.enumerated() {
            let numStr = "\(idx + 1)" as NSString
            let numW = numStr.size(withAttributes: [.font: numFont]).width
            let textW = (cand as NSString).size(withAttributes: [.font: sinhalaFont]).width
            let pillW = ceil(8 + numW + 5 + textW + 9)
            rects.append(NSRect(x: x, y: y, width: pillW, height: pillHeight))
            x += pillW + pillGap
        }
        candidateRects = rects

        let headerMinW: CGFloat = 250
        let totalW = max(headerMinW, x - pillGap + horizontalPad)
        let totalH = headerHeight + candRowHeight + footerHeight + 4

        frame = NSRect(origin: .zero, size: NSSize(width: totalW, height: totalH))
        needsDisplay = true
        return NSSize(width: totalW, height: totalH)
    }

    override func draw(_ dirtyRect: NSRect) {
        let bounds = self.bounds

        // Rounded dark translucent background
        let bgPath = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 10, yRadius: 10)
        NSColor(calibratedRed: 0.10, green: 0.10, blue: 0.12, alpha: 0.96).setFill()
        bgPath.fill()

        // Emerald border
        NSColor(calibratedRed: 0.20, green: 0.83, blue: 0.60, alpha: 0.42).setStroke()
        bgPath.lineWidth = 1.0
        bgPath.stroke()

        // Header background strip
        let headerRect = NSRect(x: 1, y: 1, width: bounds.width - 2, height: headerHeight - 1)
        NSColor(white: 1.0, alpha: 0.05).setFill()
        NSBezierPath(rect: headerRect).fill()

        // Header title: "පැන්සල"
        let brandStr = "පැන්සල" as NSString
        brandStr.draw(
            at: NSPoint(x: horizontalPad, y: 5),
            withAttributes: [
                .font: headerFont,
                .foregroundColor: NSColor(calibratedRed: 0.20, green: 0.83, blue: 0.60, alpha: 1.0)
            ]
        )

        // Singlish token badge
        let brandW = brandStr.size(withAttributes: [.font: headerFont]).width
        let tokenStr = token as NSString
        let tokenSize = tokenStr.size(withAttributes: [.font: tokenFont])
        let tokenPill = NSRect(x: horizontalPad + brandW + 8, y: 4, width: tokenSize.width + 10, height: 18)
        NSColor(calibratedRed: 0.98, green: 0.75, blue: 0.14, alpha: 0.15).setFill()
        NSBezierPath(roundedRect: tokenPill, xRadius: 4, yRadius: 4).fill()
        tokenStr.draw(
            at: NSPoint(x: tokenPill.minX + 5, y: 5),
            withAttributes: [
                .font: tokenFont,
                .foregroundColor: NSColor(calibratedRed: 0.98, green: 0.75, blue: 0.14, alpha: 1.0)
            ]
        )

        // Mode pill on right
        let modeText = (outputMode == .fm ? "FM Office" : "Unicode") as NSString
        let modeSize = modeText.size(withAttributes: [.font: numFont])
        let modeRect = NSRect(
            x: bounds.width - horizontalPad - modeSize.width - 12,
            y: 5,
            width: modeSize.width + 12,
            height: 16
        )
        let modeBg = outputMode == .fm
            ? NSColor(calibratedRed: 0.96, green: 0.62, blue: 0.04, alpha: 0.25)
            : NSColor(calibratedRed: 0.06, green: 0.72, blue: 0.50, alpha: 0.25)
        let modeFg = outputMode == .fm
            ? NSColor(calibratedRed: 0.99, green: 0.83, blue: 0.30, alpha: 1.0)
            : NSColor(calibratedRed: 0.43, green: 0.90, blue: 0.72, alpha: 1.0)
        modeBg.setFill()
        NSBezierPath(roundedRect: modeRect, xRadius: 8, yRadius: 8).fill()
        modeText.draw(
            at: NSPoint(x: modeRect.minX + 6, y: 6),
            withAttributes: [.font: numFont, .foregroundColor: modeFg]
        )

        // Candidate pills
        for (idx, rect) in candidateRects.enumerated() where idx < candidates.count {
            let isSelected = idx == selectedIndex
            let isHovered = idx == hoveredIndex

            let pillPath = NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6)
            if isSelected {
                NSColor(calibratedRed: 0.02, green: 0.59, blue: 0.41, alpha: 1.0).setFill()
                pillPath.fill()
                NSColor(calibratedRed: 0.20, green: 0.83, blue: 0.60, alpha: 0.9).setStroke()
                pillPath.lineWidth = 1.0
                pillPath.stroke()
            } else if isHovered {
                NSColor(white: 1.0, alpha: 0.16).setFill()
                pillPath.fill()
            } else {
                NSColor(white: 1.0, alpha: 0.06).setFill()
                pillPath.fill()
            }

            let numStr = "\(idx + 1)" as NSString
            let numColor = isSelected ? NSColor(white: 1.0, alpha: 0.85) : NSColor(white: 0.65, alpha: 1.0)
            numStr.draw(
                at: NSPoint(x: rect.minX + 7, y: rect.minY + 7),
                withAttributes: [.font: numFont, .foregroundColor: numColor]
            )

            let numW = numStr.size(withAttributes: [.font: numFont]).width
            let candStr = candidates[idx] as NSString
            candStr.draw(
                at: NSPoint(x: rect.minX + 7 + numW + 5, y: rect.minY + 3),
                withAttributes: [
                    .font: sinhalaFont,
                    .foregroundColor: NSColor.white
                ]
            )
        }

        // Footer bar
        let footerY = headerHeight + candRowHeight + 2
        NSColor(white: 0.0, alpha: 0.22).setFill()
        NSBezierPath(rect: NSRect(x: 1, y: footerY, width: bounds.width - 2, height: footerHeight + 1)).fill()

        let hint = "Space: Sinhala • ⇧Space/Esc: English • ↑↓/1-\(candidates.count)" as NSString
        hint.draw(
            at: NSPoint(x: horizontalPad, y: footerY + 3),
            withAttributes: [
                .font: footerFont,
                .foregroundColor: NSColor(white: 0.62, alpha: 1.0)
            ]
        )
    }

    override func mouseMoved(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        let newHover = candidateRects.firstIndex(where: { $0.contains(pt) })
        if newHover != hoveredIndex {
            hoveredIndex = newHover
            needsDisplay = true
        }
    }

    override func mouseExited(with event: NSEvent) {
        if hoveredIndex != nil {
            hoveredIndex = nil
            needsDisplay = true
        }
    }

    override func mouseDown(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        if let idx = candidateRects.firstIndex(where: { $0.contains(pt) }) {
            onCandidateClick?(idx)
        }
    }
}
