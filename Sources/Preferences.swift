import Foundation

enum OutputMode: String {
    case unicode
    case fm
}

enum InlinePreviewMode: String {
    case singlish   // Classic Pencil: shows Singlish inline underlined, commits Sinhala on Space/Enter
    case liveSinhala // Live preview: shows Sinhala inline as you type
}

final class PencilPreferences {
    static let shared = PencilPreferences()
    private let defaults = UserDefaults.standard

    private let outputModeKey = "pencil_output_mode"
    private let inlineModeKey = "pencil_inline_mode"

    var outputMode: OutputMode {
        get {
            guard let raw = defaults.string(forKey: outputModeKey),
                  let mode = OutputMode(rawValue: raw) else {
                return .unicode
            }
            return mode
        }
        set {
            defaults.set(newValue.rawValue, forKey: outputModeKey)
        }
    }

    var inlineMode: InlinePreviewMode {
        get {
            guard let raw = defaults.string(forKey: inlineModeKey),
                  let mode = InlinePreviewMode(rawValue: raw) else {
                return .singlish
            }
            return mode
        }
        set {
            defaults.set(newValue.rawValue, forKey: inlineModeKey)
        }
    }
}
