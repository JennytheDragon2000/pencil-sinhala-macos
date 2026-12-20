import Foundation

/// Converts Sinhala Unicode text into Legacy FM Abhaya / FMDerana ASCII encoding (Office Mode)
enum FMConverter {
    private static let zwj: UnicodeScalar = "\u{200D}"
    private static let hal: UnicodeScalar = "\u{0DCA}"

    private static let flagHalLetters: Set<UnicodeScalar> = [
        "ඛ", "ච", "ට", "ඩ", "බ", "ම", "ඹ", "ව", "ධ", "ඬ", "ඳ", "ඟ"
    ]

    private static let curvedULetters: Set<UnicodeScalar> = [
        "ක", "ග", "ත", "න", "භ", "ශ", "ඝ", "ඟ", "ඥ", "ඣ"
    ]

    private static let fmConsonants: [UnicodeScalar: String] = [
        "ක": "l", "ඛ": "L", "ග": ".", "ඝ": ">", "ඞ": "Ù", "ඟ": "Õ",
        "ච": "p", "ඡ": "P", "ජ": "c", "ඣ": "C", "ඤ": "[", "ඥ": "{", "ඦ": "Ê",
        "ට": "g", "ඨ": "G", "ඩ": "v", "ඪ": "V", "ණ": "K", "ඬ": "ඬ",
        "ත": ";", "ථ": ":", "ද": "o", "ධ": "O", "න": "k", "ඳ": "÷",
        "ප": "m", "ඵ": "M", "බ": "n", "භ": "N", "ම": "u", "ඹ": "U",
        "ය": "h", "ර": "r", "ල": ",", "ව": "j", "ශ": "Y", "ෂ": "I",
        "ස": "i", "හ": "y", "ළ": "<", "ෆ": "F"
    ]

    private static let fmIndependentVowels: [UnicodeScalar: String] = [
        "අ": "w", "ආ": "wd", "ඇ": "we", "ඈ": "wE",
        "ඉ": "b", "ඊ": "B", "උ": "W", "ඌ": "W!",
        "ඍ": "R", "ඎ": "RD", "එ": "t", "ඒ": "ta",
        "ඓ": "ft", "ඔ": "T", "ඕ": "Ta", "ඖ": "T!",
        "ං": "x", "ඃ": "X"
    ]

    private static func isVowelSign(_ s: UnicodeScalar) -> Bool {
        let v = s.value
        return v == 0x0DCA || (v >= 0x0DCF && v <= 0x0DDF) || v == 0x0DF2 || v == 0x0DF3
    }

    static func unicodeToFM(_ input: String) -> String {
        guard !input.isEmpty else { return "" }
        let scalars = Array(input.unicodeScalars)
        let len = scalars.count
        var i = 0
        var out = ""

        while i < len {
            let sc = scalars[i]
            var hasRepaya = false

            // Repaya: ර + ් + ZWJ + consonant
            if sc == "ර" &&
                i + 3 < len &&
                scalars[i + 1] == hal &&
                scalars[i + 2] == zwj &&
                fmConsonants[scalars[i + 3]] != nil {
                hasRepaya = true
                i += 3
            }

            let base = scalars[i]
            guard let fmBase = fmConsonants[base] else {
                if hasRepaya { out += "ra" }
                out += fmIndependentVowels[base] ?? String(base)
                i += 1
                continue
            }

            i += 1

            var hasRakar = false
            var hasYans = false
            if i + 2 < len && scalars[i] == hal && scalars[i + 1] == zwj {
                if scalars[i + 2] == "ර" {
                    hasRakar = true
                    i += 3
                } else if scalars[i + 2] == "ය" {
                    hasYans = true
                    i += 3
                }
            }

            var vowelSign: UnicodeScalar? = nil
            if i < len && isVowelSign(scalars[i]) {
                vowelSign = scalars[i]
                i += 1
            }

            let rakarStr = hasRakar ? "`" : ""
            let yansStr = hasYans ? "H" : ""
            let repayaStr = hasRepaya ? "~" : ""

            if !hasRakar && !hasYans {
                if base == "ර" && vowelSign?.value == 0x0DD4 {
                    out += "re" + repayaStr
                    continue
                }
                if base == "ර" && vowelSign?.value == 0x0DD6 {
                    out += "rE" + repayaStr
                    continue
                }
                if base == "ළ" && vowelSign?.value == 0x0DD4 {
                    out += "J" + repayaStr
                    continue
                }
            }

            let halChar = (flagHalLetters.contains(base) && !hasYans) ? "A" : "a"
            let uChar = (curvedULetters.contains(base) && !hasYans && !hasRakar) ? "+" : "q"
            let uuChar = (curvedULetters.contains(base) && !hasYans && !hasRakar) ? "=" : "Q"
            let core = fmBase + rakarStr + yansStr

            guard let vs = vowelSign else {
                out += core + repayaStr
                continue
            }

            switch vs.value {
            case 0x0DCA: out += core + halChar + repayaStr
            case 0x0DCF: out += core + "d" + repayaStr
            case 0x0DD0: out += core + "e" + repayaStr
            case 0x0DD1: out += core + "E" + repayaStr
            case 0x0DD2: out += core + "s" + repayaStr
            case 0x0DD3: out += core + "S" + repayaStr
            case 0x0DD4: out += core + uChar + repayaStr
            case 0x0DD6: out += core + uuChar + repayaStr
            case 0x0DD8: out += core + "D" + repayaStr
            case 0x0DF2: out += core + "DD" + repayaStr
            case 0x0DD9: out += "f" + core + repayaStr
            case 0x0DDA: out += "f" + core + halChar + repayaStr
            case 0x0DDB: out += "ff" + core + repayaStr
            case 0x0DDC: out += "f" + core + "d" + repayaStr
            case 0x0DDD: out += "f" + core + "da" + repayaStr
            case 0x0DDE: out += "f" + core + "!" + repayaStr
            default: out += core + String(vs) + repayaStr
            }
        }

        return out
    }
}
