import Foundation

@main
enum EngineTests {
    static func main() {
        var passed = 0
        var failed = 0

        func expectEqual(_ actual: String, _ expected: String, _ label: String) {
            if actual == expected {
                passed += 1
            } else {
                failed += 1
                print("  ✗ \(label): expected '\(expected)', got '\(actual)'")
            }
        }

        func expectTrue(_ cond: Bool, _ label: String) {
            if cond {
                passed += 1
            } else {
                failed += 1
                print("  ✗ \(label)")
            }
        }

        let engine = SinhalaEngine()
        engine.clearLearnedWords()
        engine.resetCustomMappings()

        print("\nPencil Sinhala macOS — Swift Engine & FM Converter Tests\n")

        // Vowels
        expectEqual(engine.transliterateWord("a"), "අ", "vowel a")
        expectEqual(engine.transliterateWord("aa"), "ආ", "vowel aa")
        expectEqual(engine.transliterateWord("ae"), "ඇ", "vowel ae")
        expectEqual(engine.transliterateWord("aae"), "ඈ", "vowel aae")
        expectEqual(engine.transliterateWord("i"), "ඉ", "vowel i")
        expectEqual(engine.transliterateWord("ii"), "ඊ", "vowel ii")
        expectEqual(engine.transliterateWord("u"), "උ", "vowel u")
        expectEqual(engine.transliterateWord("uu"), "ඌ", "vowel uu")
        expectEqual(engine.transliterateWord("ee"), "ඒ", "vowel ee")
        expectEqual(engine.transliterateWord("oo"), "ඕ", "vowel oo")

        // Consonants & Pili
        expectEqual(engine.transliterateWord("k"), "ක්", "hal kirima k")
        expectEqual(engine.transliterateWord("ka"), "ක", "ka")
        expectEqual(engine.transliterateWord("kaa"), "කා", "kaa")
        expectEqual(engine.transliterateWord("kae"), "කැ", "kae")
        expectEqual(engine.transliterateWord("kee"), "කේ", "kee")
        expectEqual(engine.transliterateWord("koo"), "කෝ", "koo")
        expectEqual(engine.transliterateWord("tha"), "ත", "dental tha")
        expectEqual(engine.transliterateWord("ta"), "ට", "retroflex ta")
        expectEqual(engine.transliterateWord("da"), "ඩ", "retroflex da")
        expectEqual(engine.transliterateWord("dha"), "ද", "dental dha")
        expectEqual(engine.transliterateWord("Da"), "ඪ", "aspirated retroflex Da")
        expectEqual(engine.transliterateWord("Dha"), "ධ", "aspirated dental Dha")
        expectEqual(engine.getCandidates("da").first ?? "", "ඩ", "candidate #1 for da")
        expectTrue(engine.getCandidates("da").contains("ද"), "candidate #2 for da includes ද")
        expectEqual(engine.transliterateWord("Na"), "ණ", "retroflex Na")
        expectEqual(engine.transliterateWord("La"), "ළ", "retroflex La")

        // Custom mapping overrides (live editability)
        engine.setConsonantOverride(key: "d", value: "ද")
        expectEqual(engine.transliterateWord("da"), "ද", "custom override d -> ද")
        expectTrue(engine.getCandidates("da").contains("ඩ"), "flipped alternate includes ඩ when d -> ද")
        engine.setWordOverride(key: "sl", value: "ශ්‍රී ලංකාව")
        expectEqual(engine.getCandidates("sl").first ?? "", "ශ්‍රී ලංකාව", "custom word override sl")
        engine.resetCustomMappings()
        expectEqual(engine.transliterateWord("da"), "ඩ", "reset restores default d -> ඩ")

        // Mixed English-in-Sinhala helpers
        expectEqual(engine.getCandidates("PDF").first ?? "", "PDF", "ALL-CAPS acronym PDF stays English #1")
        expectEqual(engine.getCandidates("meeting").last ?? "", "meeting", "raw English word offered as last candidate")

        // Conjuncts & Sanyaka
        expectEqual(engine.transliterateWord("pra"), "ප්\u{200D}ර", "rakaransaya pra")
        expectEqual(engine.transliterateWord("shrii"), "ශ්\u{200D}රී", "shrii")
        expectEqual(engine.transliterateWord("vidhyaawa"), "විද්\u{200D}යාව", "yansaya vidhyaawa")
        expectEqual(engine.getCandidates("vidyaawa").first ?? "", "විද්\u{200D}යාව", "dict vidyaawa")
        expectEqual(engine.transliterateWord("akshara"), "අක්ෂර", "ksha akshara")
        expectEqual(engine.transliterateWord("ganga"), "ගඟ", "sanyaka ganga")
        expectEqual(engine.transliterateWord("mang"), "මං", "anusvara mang")

        // Dictionary & Candidate Ranking
        expectEqual(engine.getCandidates("ayubowan").first ?? "", "ආයුබෝවන්", "dict ayubowan")
        expectEqual(engine.getCandidates("kohomada").first ?? "", "කොහොමද", "dict kohomada")
        expectEqual(engine.getCandidates("amma").first ?? "", "අම්මා", "dict amma")
        expectEqual(engine.getCandidates("sinhala").first ?? "", "සිංහල", "dict sinhala")
        expectEqual(engine.getCandidates("lankawa").first ?? "", "ලංකාව", "dict lankawa")
        expectEqual(engine.getCandidates("podi").first ?? "", "පොඩි", "dict podi")
        expectEqual(engine.getCandidates("wadak").first ?? "", "වැඩක්", "dict wadak")
        expectTrue(engine.getCandidates("dharmaya").contains("ධර්‍මය"), "repaya candidate for dharmaya")

        // FM Converter
        expectEqual(FMConverter.unicodeToFM("කෙ"), "fl", "FM kombuwa reordering")
        expectEqual(FMConverter.unicodeToFM("කොහොමද"), "fldfyduo", "FM kohomada")
        expectEqual(FMConverter.unicodeToFM("අම්මා"), "wuAud", "FM amma")
        expectEqual(FMConverter.unicodeToFM("සිංහල"), "isxy,", "FM sinhala")
        expectEqual(FMConverter.unicodeToFM("රු"), "re", "FM ru")
        expectEqual(FMConverter.unicodeToFM("රූ"), "rE", "FM ruu")
        expectEqual(FMConverter.unicodeToFM("ළු"), "J", "FM lu")
        expectEqual(FMConverter.unicodeToFM("ප්‍ර"), "m`", "FM rakaransaya")
        expectEqual(FMConverter.unicodeToFM("ක්‍ය"), "lH", "FM yansaya")

        print("Passed: \(passed), Failed: \(failed)\n")
        if failed > 0 {
            exit(1)
        }
    }
}
