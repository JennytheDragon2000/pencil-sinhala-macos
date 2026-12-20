import Foundation

/// Pencil Sinhala (පැන්සල) — Native Swift Phonetic Singlish-to-Sinhala Engine
final class SinhalaEngine {
    static let shared = SinhalaEngine()

    private let zwj = "\u{200D}"
    private let hal = "\u{0DCA}" // ්

    private struct VariantOptions {
        var ngAsAnusvara = false
        var nAsAnusvara = false
        var ndAsSanyaka = false
        var useRepaya = false
        var dAsRetroflex = false
        var dhAsAspirated = false
        var tAsDental = false
        var lAsRetroflex = false
        var nAsRetroflex = false
        var shAsRetroflex = false
        var mbAsCluster = false
        var eeAsLongI = false
        var ooAsLongU = false
        var ruAsGataPilla = false
        var noYansaya = false
    }

    // Independent Vowels (Swara) — longest match first
    private let independentVowels: [(String, String)] = [
        ("aeae", "ඈ"),
        ("\\aa", "ඈ"),
        ("aae", "ඈ"),
        ("aee", "ඈ"),
        ("ruu", "ඎ"),
        ("\\rr", "ඎ"),
        ("aa", "ආ"),
        ("ae", "ඇ"),
        ("\\a", "ඇ"),
        ("ii", "ඊ"),
        ("ie", "ඊ"),
        ("uu", "ඌ"),
        ("ee", "ඒ"),
        ("ea", "ඒ"),
        ("ai", "ඓ"),
        ("ei", "ඓ"),
        ("oo", "ඕ"),
        ("oe", "ඕ"),
        ("au", "ඖ"),
        ("ou", "ඖ"),
        ("\\r", "ඍ"),
        ("a", "අ"),
        ("A", "ආ"),
        ("q", "ඇ"),
        ("Q", "ඈ"),
        ("i", "ඉ"),
        ("I", "ඊ"),
        ("u", "උ"),
        ("U", "ඌ"),
        ("e", "එ"),
        ("E", "ඒ"),
        ("o", "ඔ"),
        ("O", "ඕ"),
        ("R", "ඍ")
    ]

    // Dependent Vowel Signs (Pili) — longest match first
    private let vowelSigns: [(String, String)] = [
        ("aeae", "\u{0DD1}"), // ෑ
        ("\\aa", "\u{0DD1}"), // ෑ
        ("aae", "\u{0DD1}"),  // ෑ
        ("aee", "\u{0DD1}"),  // ෑ
        ("\\rr", "\u{0DF2}"), // ෲ
        ("\\ru", "\u{0DD8}"), // ෘ
        ("aa", "\u{0DCF}"),   // ා
        ("ae", "\u{0DD0}"),   // ැ
        ("\\a", "\u{0DD0}"),  // ැ
        ("ii", "\u{0DD3}"),   // ී
        ("ie", "\u{0DD3}"),   // ී
        ("uu", "\u{0DD6}"),   // ූ
        ("ee", "\u{0DDA}"),   // ේ
        ("ea", "\u{0DDA}"),   // ේ
        ("ai", "\u{0DDB}"),   // ෛ
        ("ei", "\u{0DDB}"),   // ෛ
        ("oo", "\u{0DDD}"),   // ෝ
        ("oe", "\u{0DDD}"),   // ෝ
        ("au", "\u{0DDE}"),   // ෞ
        ("ou", "\u{0DDE}"),   // ෞ
        ("\\r", "\u{0DD8}"),  // ෘ
        ("a", ""),            // inherent vowel
        ("A", "\u{0DCF}"),    // ා
        ("q", "\u{0DD0}"),    // ැ
        ("Q", "\u{0DD1}"),    // ෑ
        ("i", "\u{0DD2}"),    // ි
        ("I", "\u{0DD3}"),    // ී
        ("u", "\u{0DD4}"),    // ු
        ("U", "\u{0DD6}"),    // ූ
        ("e", "\u{0DD9}"),    // ෙ
        ("E", "\u{0DDA}"),    // ේ
        ("o", "\u{0DDC}"),    // ො
        ("O", "\u{0DDD}"),    // ෝ
        ("R", "\u{0DD8}")     // ෘ
    ]

    private let specialSigns: [(String, String)] = [
        ("\\n", "\u{0D82}"), // ං
        ("\\h", "\u{0D83}"), // ඃ
        ("H", "\u{0D83}"),   // ඃ
        ("x", "\u{0D82}")    // ං
    ]

    // Consonants — longest match first
    private let consonants: [(String, String)] = [
        ("nndh", "ඳ"),
        ("nndj", "ඦ"),
        ("nng", "ඟ"),
        ("nnd", "ඬ"),
        ("nmb", "ඹ"),
        ("ksh", "ක්ෂ"),
        ("chh", "ඡ"),
        ("thh", "ථ"),
        ("dhh", "ධ"),
        ("\\ng", "ඞ"),
        ("NG", "ඞ"),
        ("KN", "ඤ"),
        ("GN", "ඥ"),
        ("DD", "ඪ"),
        ("kh", "ඛ"),
        ("gh", "ඝ"),
        ("ch", "ච"),
        ("jh", "ඣ"),
        ("th", "ත"),
        ("Th", "ථ"),
        ("TH", "ථ"),
        ("dh", "ද"),
        ("Dh", "ධ"),
        ("DH", "ධ"),
        ("ph", "ඵ"),
        ("bh", "භ"),
        ("sh", "ශ"),
        ("Sh", "ෂ"),
        ("SH", "ෂ"),
        ("gn", "ඥ"),
        ("kn", "ඤ"),
        ("nj", "ඦ"),
        ("mb", "ඹ"),
        ("k", "ක"),
        ("K", "ඛ"),
        ("g", "ග"),
        ("G", "ඝ"),
        ("c", "ච"),
        ("C", "ඡ"),
        ("j", "ජ"),
        ("J", "ඣ"),
        ("t", "ට"),
        ("T", "ඨ"),
        ("d", "ද"),
        ("D", "ඩ"),
        ("n", "න"),
        ("N", "ණ"),
        ("p", "ප"),
        ("P", "ඵ"),
        ("b", "බ"),
        ("B", "භ"),
        ("m", "ම"),
        ("y", "ය"),
        ("r", "ර"),
        ("l", "ල"),
        ("L", "ළ"),
        ("v", "ව"),
        ("w", "ව"),
        ("V", "ව"),
        ("W", "ව"),
        ("s", "ස"),
        ("S", "ෂ"),
        ("h", "හ"),
        ("f", "ෆ"),
        ("F", "ෆ")
    ]

    private let rakaransaBase: Set<String> = [
        "ක", "ඛ", "ග", "ඝ", "ච", "ජ", "ට", "ඩ", "ත", "ථ", "ද", "ධ",
        "ප", "ඵ", "බ", "භ", "ම", "ව", "ශ", "ෂ", "ස", "ෆ"
    ]

    private let yansayaBase: Set<String> = [
        "ක", "ඛ", "ග", "ඝ", "ච", "ජ", "ට", "ඩ", "ණ", "ත", "ථ", "ද", "ධ",
        "න", "ප", "ඵ", "බ", "භ", "ම", "ල", "ව", "ශ", "ෂ", "ස", "හ", "ෆ"
    ]

    // Built-in Sri Lankan everyday Singlish dictionary
    private let commonDictionary: [String: [String]] = [
        // Greetings & polite phrases
        "ayubowan": ["ආයුබෝවන්"],
        "aayubowan": ["ආයුබෝවන්"],
        "kohomada": ["කොහොමද"],
        "kohomadha": ["කොහොමද"],
        "sthuthi": ["ස්තුතියි", "ස්තුති"],
        "sthuthiyi": ["ස්තුතියි"],
        "sthoothi": ["ස්තූතියි"],
        "bohomathma": ["බොහොමත්ම"],
        "bohoma": ["බොහොම"],
        "karunakarala": ["කරුණාකරලා", "කරුණාකරල"],
        "samawenna": ["සමාවෙන්න"],
        "samaawenna": ["සමාවෙන්න"],
        "suba": ["සුබ", "සුභ"],
        "subha": ["සුභ", "සුබ"],
        "udasanak": ["උදෑසනක්"],
        "udaesanak": ["උදෑසනක්"],
        "rathriyak": ["රාත්‍රියක්"],
        "dawasak": ["දවසක්"],
        "dawasa": ["දවස"],
        "upandinayak": ["උපන්දිනයක්"],
        "upandina": ["උපන්දින"],

        // Pronouns & people
        "mama": ["මම"],
        "mata": ["මට"],
        "mage": ["මගේ", "මගෙ"],
        "magee": ["මගේ"],
        "api": ["අපි"],
        "apita": ["අපිට"],
        "ape": ["අපේ", "අපෙ"],
        "apee": ["අපේ"],
        "oya": ["ඔයා", "ඔය"],
        "oyaa": ["ඔයා"],
        "oyata": ["ඔයාට", "ඔයට"],
        "oyaata": ["ඔයාට"],
        "oyage": ["ඔයාගේ", "ඔයාගෙ"],
        "oyagee": ["ඔයාගේ"],
        "oba": ["ඔබ"],
        "obata": ["ඔබට"],
        "obe": ["ඔබේ"],
        "eya": ["එයා", "එය"],
        "eyaa": ["එයා"],
        "eyata": ["එයාට"],
        "eyage": ["එයාගේ"],
        "eyala": ["එයාලා", "එයාල"],
        "eyalaa": ["එයාලා"],
        "eyaala": ["එයාලා"],
        "ohu": ["ඔහු"],
        "ohuta": ["ඔහුට"],
        "ohuge": ["ඔහුගේ"],
        "aya": ["ඇය", "අය"],
        "aeya": ["ඇය"],
        "ayata": ["ඇයට", "අයට"],
        "owun": ["ඔවුන්"],
        "minissu": ["මිනිස්සු"],
        "miniha": ["මිනිහා", "මිනිහ"],
        "lamaya": ["ළමයා", "ලමයා"],
        "lamai": ["ළමයි", "ලමයි"],
        "lamayi": ["ළමයි"],
        "yaluwa": ["යාලුවා", "යාළුවා"],
        "yaaluwa": ["යාළුවා", "යාලුවා"],
        "yaluwo": ["යාලුවෝ", "යාළුවෝ"],
        "amma": ["අම්මා", "අම්ම"],
        "ammaa": ["අම්මා"],
        "thaththa": ["තාත්තා", "තාත්ත"],
        "thaaththa": ["තාත්තා"],
        "akka": ["අක්කා", "අක්ක"],
        "akkaa": ["අක්කා"],
        "ayya": ["අයියා", "අයිය"],
        "ayiya": ["අයියා"],
        "aiyya": ["අයියා"],
        "malli": ["මල්ලි", "මල්ලී"],
        "nangi": ["නංගි", "නංගී"],
        "achchi": ["ආච්චි"],
        "seeya": ["සීයා"],
        "putha": ["පුතා", "පුත"],
        "duwa": ["දුව"],
        "baba": ["බබා"],

        // Places & Sri Lanka
        "sinhala": ["සිංහල"],
        "singhala": ["සිංහල"],
        "lanka": ["ලංකා", "ලංකාව"],
        "lankawa": ["ලංකාව"],
        "lankaawa": ["ලංකාව"],
        "sri": ["ශ්‍රී"],
        "shri": ["ශ්‍රී"],
        "shrii": ["ශ්‍රී"],
        "colombo": ["කොළඹ"],
        "kolamba": ["කොළඹ"],
        "kandy": ["මහනුවර"],
        "nuwara": ["නුවර"],
        "galle": ["ගාල්ල"],
        "gaalla": ["ගාල්ල"],
        "rata": ["රට", "රටේ"],
        "rate": ["රටේ"],
        "gama": ["ගම"],
        "game": ["ගමේ"],
        "gedara": ["ගෙදර"],
        "gedhara": ["ගෙදර"],
        "kade": ["කඩේ", "කඩෙ"],
        "kadee": ["කඩේ"],
        "iskole": ["ඉස්කෝලේ", "ඉස්කෝලෙ"],
        "pasala": ["පාසල"],
        "paasala": ["පාසල"],
        "pansala": ["පන්සල"],
        "palliya": ["පල්ලිය"],
        "kovila": ["කෝවිල"],
        "pare": ["පාරේ", "පාරෙ"],
        "paara": ["පාර"],
        "kamaraya": ["කාමරය"],
        "kaamaraya": ["කාමරය"],

        // Core verbs
        "yanawa": ["යනවා", "යනව"],
        "yanawaa": ["යනවා"],
        "yanna": ["යන්න"],
        "giya": ["ගියා", "ගිය"],
        "giyaa": ["ගියා"],
        "enawa": ["එනවා", "එනව"],
        "enawaa": ["එනවා"],
        "enna": ["එන්න"],
        "awa": ["ආවා", "ආව"],
        "aawa": ["ආවා"],
        "kanawa": ["කනවා", "කනව"],
        "kanna": ["කන්න"],
        "kawa": ["කෑවා", "කාවා"],
        "kaewa": ["කෑවා"],
        "kaema": ["කෑම", "කැම"],
        "bonawa": ["බොනවා", "බොනව"],
        "bonna": ["බොන්න"],
        "biwwa": ["බිව්වා"],
        "karanawa": ["කරනවා", "කරනව"],
        "karanna": ["කරන්න"],
        "kala": ["කළා", "කලා", "කල"],
        "kalaa": ["කළා", "කලා"],
        "kale": ["කළේ", "කලේ"],
        "karee": ["කරේ"],
        "innawa": ["ඉන්නවා", "ඉන්නව"],
        "inna": ["ඉන්න"],
        "hitiya": ["හිටියා", "හිටිය"],
        "balanawa": ["බලනවා", "බලනව"],
        "balanna": ["බලන්න"],
        "baluwa": ["බැලුවා", "බලුවා"],
        "baeluwa": ["බැලුවා"],
        "kiyanawa": ["කියනවා", "කියනව"],
        "kiyanna": ["කියන්න"],
        "kiwwa": ["කිව්වා", "කිව්ව"],
        "kiuwa": ["කිව්වා"],
        "ahanawa": ["අහනවා", "අහනව"],
        "ahanna": ["අහන්න"],
        "ahuwa": ["ඇහුවා"],
        "denawa": ["දෙනවා", "දෙනව"],
        "denna": ["දෙන්න"],
        "dunna": ["දුන්නා", "දුන්න"],
        "gannawa": ["ගන්නවා", "ගන්නව"],
        "ganna": ["ගන්න"],
        "gaththa": ["ගත්තා", "ගත්ත"],
        "dannawa": ["දන්නවා", "දන්නව"],
        "danna": ["දන්න", "දාන්න"],
        "daanna": ["දාන්න"],
        "liyanawa": ["ලියනවා", "ලියනව"],
        "liyanna": ["ලියන්න"],
        "liwwa": ["ලිව්වා"],
        "kiyawanna": ["කියවන්න"],
        "hithanawa": ["හිතනවා", "හිතනව"],
        "hithanna": ["හිතන්න"],
        "hithuwa": ["හිතුවා"],
        "therenawa": ["තේරෙනවා", "තේරෙනව"],
        "theerenawa": ["තේරෙනවා"],
        "theruna": ["තේරුණා", "තේරුනා"],
        "penawa": ["පේනවා", "පෙනවා"],
        "peenawa": ["පේනවා"],
        "wenawa": ["වෙනවා", "වෙනව"],
        "wenna": ["වෙන්න"],
        "una": ["උනා", "වුණා", "වුනා"],
        "wuna": ["වුණා", "වුනා"],
        "wunaa": ["වුණා"],
        "thiyenawa": ["තියෙනවා", "තියෙනව"],
        "thiyanawa": ["තියනවා", "තියෙනවා"],
        "thibba": ["තිබ්බා", "තිබ්බ"],
        "thibuna": ["තිබුණා", "තිබුනා"],
        "nida": ["නිදා"],
        "nidaganna": ["නිදාගන්න"],
        "nidi": ["නිදි"],
        "wada": ["වැඩ", "වඩා", "වද"],
        "wadak": ["වැඩක්", "වදක්"],
        "waeda": ["වැඩ"],
        "wadaa": ["වඩා"],

        // Adjectives, adverbs, connectors, common words
        "ow": ["ඔව්"],
        "owu": ["ඔව්"],
        "na": ["නෑ", "නැහැ", "න"],
        "nae": ["නෑ", "නැ"],
        "naae": ["නෑ"],
        "naa": ["නෑ", "නා"],
        "naha": ["නැහැ"],
        "naeha": ["නැහැ"],
        "nathi": ["නැති"],
        "naethi": ["නැති"],
        "nathnam": ["නැත්නම්"],
        "hari": ["හරි"],
        "hariyatama": ["හරියටම"],
        "honda": ["හොඳ", "හොද"],
        "hondai": ["හොඳයි", "හොදයි"],
        "hondayi": ["හොඳයි"],
        "hoda": ["හොඳ", "හොද"],
        "hodai": ["හොඳයි", "හොදයි"],
        "hodayi": ["හොඳයි"],
        "naraka": ["නරක"],
        "lassana": ["ලස්සන"],
        "lassanai": ["ලස්සනයි"],
        "loku": ["ලොකු"],
        "podi": ["පොඩි"],
        "aluth": ["අලුත්", "අළුත්"],
        "parana": ["පරණ", "පරන"],
        "godak": ["ගොඩක්"],
        "godaak": ["ගොඩාක්", "ගොඩක්"],
        "tikak": ["ටිකක්"],
        "tika": ["ටික"],
        "tikaak": ["ටිකක්"],
        "puluwan": ["පුළුවන්", "පුලුවන්"],
        "ba": ["බෑ", "බැහැ"],
        "bae": ["බෑ", "බැ"],
        "baae": ["බෑ"],
        "baha": ["බැහැ"],
        "one": ["ඕනේ", "ඕන", "ඕනෙ"],
        "oone": ["ඕනේ", "ඕන"],
        "ona": ["ඕන", "ඕනා"],
        "oona": ["ඕනා", "ඕන"],
        "epa": ["එපා"],
        "epaa": ["එපා"],
        "dan": ["දැන්", "දන්"],
        "daen": ["දැන්"],
        "ada": ["අද"],
        "heta": ["හෙට"],
        "iye": ["ඊයේ", "ඊයෙ"],
        "iiye": ["ඊයේ"],
        "passe": ["පස්සේ", "පස්සෙ"],
        "kalin": ["කලින්"],
        "ikmanata": ["ඉක්මනට"],
        "ikmanin": ["ඉක්මනින්"],
        "hama": ["හැම"],
        "haema": ["හැම"],
        "hamadama": ["හැමදාම"],
        "hamoma": ["හැමෝම"],
        "okkoma": ["ඔක්කොම"],
        "eka": ["එක", "ඒක"],
        "eeka": ["ඒක"],
        "ekak": ["එකක්"],
        "deka": ["දෙක"],
        "thuna": ["තුන"],
        "hathara": ["හතර"],
        "paha": ["පහ"],
        "haya": ["හය"],
        "hatha": ["හත"],
        "ata": ["අට"],
        "nawaya": ["නවය"],
        "dahaya": ["දහය"],
        "me": ["මේ", "මෙ"],
        "mee": ["මේ"],
        "meka": ["මේක"],
        "meeka": ["මේක"],
        "ara": ["අර"],
        "araka": ["අරක"],
        "oka": ["ඕක"],
        "ooka": ["ඕක"],
        "e": ["ඒ", "එ"],
        "ee": ["ඒ"],
        "ehema": ["එහෙම"],
        "mehema": ["මෙහෙම"],
        "kohe": ["කොහේ", "කොහෙ"],
        "koheda": ["කොහෙද", "කොහේද"],
        "kawda": ["කවුද", "කව්ද"],
        "kawuda": ["කවුද"],
        "kauda": ["කවුද"],
        "mokakda": ["මොකක්ද", "මොකද්ද"],
        "mokada": ["මොකද"],
        "mokadda": ["මොකද්ද", "මොකක්ද"],
        "ai": ["ඇයි", "අයි"],
        "aei": ["ඇයි"],
        "eyi": ["ඇයි"],
        "kiyatada": ["කීයටද"],
        "kiiyada": ["කීයද"],
        "kiyada": ["කීයද"],
        "kawadada": ["කවදාද"],
        "kawada": ["කවදා"],
        "eth": ["ඒත්", "එත්"],
        "eeth": ["ඒත්"],
        "namuth": ["නමුත්"],
        "saha": ["සහ"],
        "ho": ["හෝ"],
        "hoo": ["හෝ"],
        "ha": ["හා", "හ"],
        "haa": ["හා"],
        "thama": ["තමා", "තාම"],
        "thaama": ["තාම"],
        "thamai": ["තමයි"],
        "thamayi": ["තමයි"],
        "witharai": ["විතරයි"],
        "witharak": ["විතරක්"],
        "vitharai": ["විතරයි"],
        "vitharak": ["විතරක්"],
        "wage": ["වගේ", "වගෙ"],
        "wagee": ["වගේ"],
        "vage": ["වගේ"],
        "langa": ["ළඟ", "ලඟ"],
        "laga": ["ළඟ", "ලඟ"],
        "uda": ["උඩ"],
        "yata": ["යට"],
        "athule": ["ඇතුලේ", "ඇතුළේ"],
        "eliyata": ["එළියට", "එලියට"],
        "eliye": ["එළියේ", "එලියේ"],
        "issaraha": ["ඉස්සරහ"],
        "pitipasse": ["පිටිපස්සේ"],
        "madha": ["මැද"],
        "maeda": ["මැද"],
        "aththa": ["ඇත්ත"],
        "aeththa": ["ඇත්ත"],
        "aththatama": ["ඇත්තටම"],
        "aeththatama": ["ඇත්තටම"],
        "boru": ["බොරු"],
        "boruwata": ["බොරුවට"],
        "adare": ["ආදරේ", "ආදරෙ"],
        "aadare": ["ආදරේ"],
        "adarei": ["ආදරෙයි"],
        "aadarei": ["ආදරෙයි"],
        "sathuta": ["සතුට"],
        "sathutui": ["සතුටුයි"],
        "duka": ["දුක"],
        "dukai": ["දුකයි"],
        "baya": ["බය"],
        "bayai": ["බයයි"],
        "tharaha": ["තරහ", "තරහා"],
        "kamathi": ["කැමති"],
        "kaemathi": ["කැමති"],
        "akamathi": ["අකමැති"],
        "prashna": ["ප්‍රශ්න"],
        "prashnayak": ["ප්‍රශ්නයක්"],
        "uththaraya": ["උත්තරය"],
        "wathura": ["වතුර"],
        "bath": ["බත්"],
        "kiri": ["කිරි"],
        "the": ["තේ"],
        "thee": ["තේ"],
        "salli": ["සල්ලි"],
        "potha": ["පොත"],
        "poth": ["පොත්"],
        "paensala": ["පැන්සල"],
        "pensala": ["පැන්සල"],
        "pencil": ["පැන්සල"],
        "vidyawa": ["විද්‍යාව"],
        "vidyaawa": ["විද්‍යාව"],
        "dharmaya": ["ධර්මය", "ධර්‍මය"],
        "ganga": ["ගඟ", "ගංගා"],
        "handa": ["හඳ", "හඬ"],
        "kanda": ["කන්ද"],
        "muda": ["මුහුද"],
        "muhuda": ["මුහුද"],
        "gaha": ["ගහ"],
        "gas": ["ගස්"],
        "mala": ["මල"],
        "mal": ["මල්"],
        "wassa": ["වැස්ස"],
        "waessa": ["වැස්ස"],
        "ira": ["ඉර"],
        "tharu": ["තරු"],
        "ahasa": ["අහස"],
        "loke": ["ලෝකේ", "ලෝකෙ"],
        "lookaya": ["ලෝකය"],
        "lokaya": ["ලෝකය"],
        "jiwithaya": ["ජීවිතය"],
        "jeewithaya": ["ජීවිතය"],
        "kalaya": ["කාලය"],
        "kaalaya": ["කාලය"],
        "welawa": ["වෙලාව", "වේලාව"],
        "weelawa": ["වේලාව"],
        "dinaya": ["දිනය"],
        "masaya": ["මාසය"],
        "maasaya": ["මාසය"],
        "awurudda": ["අවුරුද්ද"],
        "aurudda": ["අවුරුද්ද"]
    ]

    private var userDict: [String: String] = [:]
    private let sortedDictKeys: [String]
    private let learnedURL: URL

    init() {
        self.sortedDictKeys = commonDictionary.keys.sorted()
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        let dir = appSupport.appendingPathComponent("PencilSinhala", isDirectory: true)
        self.learnedURL = dir.appendingPathComponent("learned.json")
        loadLearnedWords()
    }

    var learnedWordCount: Int {
        userDict.count
    }

    func learnWord(singlish: String, sinhala: String) {
        let key = singlish.lowercased()
        guard !key.isEmpty, !sinhala.isEmpty else { return }
        userDict[key] = sinhala
        if userDict.count > 500, let firstKey = userDict.keys.first {
            userDict.removeValue(forKey: firstKey)
        }
        saveLearnedWords()
    }

    func clearLearnedWords() {
        userDict.removeAll()
        saveLearnedWords()
    }

    private func loadLearnedWords() {
        guard let data = try? Data(contentsOf: learnedURL),
              let dict = try? JSONDecoder().decode([String: String].self, from: data) else {
            return
        }
        userDict = dict
    }

    private func saveLearnedWords() {
        let dir = learnedURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(userDict) {
            try? data.write(to: learnedURL, options: .atomic)
        }
    }

    private func startsWith(_ chars: [Character], at index: Int, _ needle: String) -> Bool {
        let nChars = Array(needle)
        guard index + nChars.count <= chars.count else { return false }
        for j in 0..<nChars.count {
            if chars[index + j] != nChars[j] { return false }
        }
        return true
    }

    private func matchPrefix(_ chars: [Character], at index: Int, table: [(String, String)]) -> (key: String, value: String)? {
        for (key, value) in table {
            if startsWith(chars, at: index, key) {
                return (key, value)
            }
        }
        return nil
    }

    private func isVowelStart(_ chars: [Character], at index: Int) -> Bool {
        matchPrefix(chars, at: index, table: vowelSigns) != nil
    }

    func transliterateWord(_ word: String) -> String {
        transliterateWord(word, options: VariantOptions())
    }

    private func transliterateWord(_ word: String, options opts: VariantOptions) -> String {
        guard !word.isEmpty else { return "" }
        let chars = Array(word)
        let len = chars.count
        var i = 0
        var out = ""

        while i < len {
            // 1. Special signs (\n -> ං, \h / H -> ඃ, x -> ං)
            if let special = matchPrefix(chars, at: i, table: specialSigns) {
                out += special.value
                i += special.key.count
                continue
            }

            // 2. Context-aware "ng"
            if startsWith(chars, at: i, "ng") && !startsWith(chars, at: i, "nng") {
                let afterNg = i + 2
                if afterNg >= len || !isVowelStart(chars, at: afterNg) {
                    out += "\u{0D82}" // ං
                    i += 2
                    continue
                }
                if opts.ngAsAnusvara {
                    out += "\u{0D82}ග"
                    i += 2
                    if let v = matchPrefix(chars, at: i, table: vowelSigns) {
                        out += v.value
                        i += v.key.count
                    }
                    continue
                }
                out += "ඟ"
                i += 2
                if let v = matchPrefix(chars, at: i, table: vowelSigns) {
                    out += v.value
                    i += v.key.count
                }
                continue
            }

            // 3. Context-aware "n" before k/g/s/h
            if opts.nAsAnusvara &&
                chars[i] == "n" &&
                !startsWith(chars, at: i, "nn") &&
                !startsWith(chars, at: i, "ng") &&
                i + 1 < len &&
                "kgshKGSH".contains(chars[i + 1]) {
                out += "\u{0D82}"
                i += 1
                continue
            }

            // 4. Context-aware "nd" -> ඳ
            if opts.ndAsSanyaka &&
                startsWith(chars, at: i, "nd") &&
                !startsWith(chars, at: i, "nnd") &&
                !startsWith(chars, at: i, "ndh") {
                let afterNd = i + 2
                if afterNd < len && isVowelStart(chars, at: afterNd) {
                    out += "ඳ"
                    i += 2
                    if let v = matchPrefix(chars, at: i, table: vowelSigns) {
                        out += v.value
                        i += v.key.count
                    }
                    continue
                }
            }

            // 5. Repaya (r + consonant)
            if opts.useRepaya &&
                chars[i] == "r" &&
                i + 1 < len &&
                !isVowelStart(chars, at: i + 1) &&
                chars[i + 1] != "r" &&
                matchPrefix(chars, at: i + 1, table: consonants) != nil {
                out += "ර" + hal + zwj
                i += 1
                continue
            }

            // 6. Consonants
            if let cons = matchPrefix(chars, at: i, table: consonants) {
                var base = cons.value

                if opts.dAsRetroflex && cons.key == "d" { base = "ඩ" }
                if opts.dhAsAspirated && cons.key == "dh" { base = "ධ" }
                if opts.tAsDental && cons.key == "t" { base = "ත" }
                if opts.lAsRetroflex && cons.key == "l" { base = "ළ" }
                if opts.nAsRetroflex && cons.key == "n" { base = "ණ" }
                if opts.shAsRetroflex && cons.key == "sh" { base = "ෂ" }
                if opts.mbAsCluster && cons.key == "mb" { base = "ම්බ" }

                i += cons.key.count

                // Rakaransaya (consonant + r + vowel or end)
                if rakaransaBase.contains(base) &&
                    i < len &&
                    chars[i] == "r" &&
                    (i + 1 == len || isVowelStart(chars, at: i + 1)) &&
                    !(opts.ruAsGataPilla && startsWith(chars, at: i, "ru")) {
                    i += 1
                    if let afterR = matchPrefix(chars, at: i, table: vowelSigns) {
                        var sign = afterR.value
                        if opts.eeAsLongI && afterR.key == "ee" { sign = "\u{0DD3}" }
                        if opts.ooAsLongU && afterR.key == "oo" { sign = "\u{0DD6}" }
                        out += base + hal + zwj + "ර" + sign
                        i += afterR.key.count
                    } else {
                        out += base + hal + zwj + "ර" + hal
                    }
                    continue
                }

                // Optional Gata-pilla (kru -> කෘ)
                if opts.ruAsGataPilla && startsWith(chars, at: i, "ru") {
                    if startsWith(chars, at: i, "ruu") {
                        out += base + "\u{0DF2}"
                        i += 3
                    } else {
                        out += base + "\u{0DD8}"
                        i += 2
                    }
                    continue
                }

                // Yansaya (consonant + y + vowel or end)
                if yansayaBase.contains(base) &&
                    i < len &&
                    chars[i] == "y" &&
                    (i + 1 == len || isVowelStart(chars, at: i + 1)) &&
                    !opts.noYansaya {
                    i += 1
                    if let afterY = matchPrefix(chars, at: i, table: vowelSigns) {
                        var sign = afterY.value
                        if opts.eeAsLongI && afterY.key == "ee" { sign = "\u{0DD3}" }
                        if opts.ooAsLongU && afterY.key == "oo" { sign = "\u{0DD6}" }
                        out += base + hal + zwj + "ය" + sign
                        i += afterY.key.count
                    } else {
                        out += base + hal + zwj + "ය" + hal
                    }
                    continue
                }

                // Following vowel sign
                if let vSign = matchPrefix(chars, at: i, table: vowelSigns) {
                    var sign = vSign.value
                    if opts.eeAsLongI && vSign.key == "ee" { sign = "\u{0DD3}" }
                    if opts.ooAsLongU && vSign.key == "oo" { sign = "\u{0DD6}" }
                    out += base + sign
                    i += vSign.key.count
                } else {
                    out += base + hal
                }
                continue
            }

            // 7. Independent Vowels
            if let indV = matchPrefix(chars, at: i, table: independentVowels) {
                var ch = indV.value
                if opts.eeAsLongI && indV.key == "ee" { ch = "ඊ" }
                if opts.ooAsLongU && indV.key == "oo" { ch = "ඌ" }
                out += ch
                i += indV.key.count
                continue
            }

            // 8. Pass-through
            out.append(chars[i])
            i += 1
        }

        return out
    }

    func getCandidates(_ rawWord: String, maxCandidates: Int = 6) -> [String] {
        guard !rawWord.isEmpty else { return [] }
        let core = rawWord
        let lower = core.lowercased()

        var seen = Set<String>()
        var results: [String] = []

        func push(_ val: String) {
            guard !val.isEmpty, !seen.contains(val) else { return }
            seen.insert(val)
            results.append(val)
        }

        // 1. User-learned word wins #1
        if let learned = userDict[lower] {
            push(learned)
        }

        // 2. Built-in dictionary match (unless user deliberately used uppercase escape letters)
        let explicitCapStarts: Set<Character> = ["D", "T", "N", "L", "S", "K", "G", "B", "P", "C", "F", "R"]
        let hasExplicitCaps = core.dropFirst().contains(where: { $0.isUppercase })
            || (core.first.map { explicitCapStarts.contains($0) } ?? false)

        if !hasExplicitCaps, let dictEntries = commonDictionary[lower] {
            for entry in dictEntries {
                push(entry)
            }
        }

        // 3. Primary phonetic transliteration
        push(transliterateWord(core, options: VariantOptions()))

        // 4. Smart phonetic variants
        if core.range(of: "[nN][kgshKGSH]", options: .regularExpression) != nil {
            var o = VariantOptions(); o.nAsAnusvara = true
            push(transliterateWord(core, options: o))
        }
        if core.range(of: "ng[aeiouAEIOU]", options: .regularExpression) != nil {
            var o = VariantOptions(); o.ngAsAnusvara = true
            push(transliterateWord(core, options: o))
        }
        if core.range(of: "nd[aeiouAEIOU]", options: .regularExpression) != nil && !core.contains("nnd") {
            var o = VariantOptions(); o.ndAsSanyaka = true
            push(transliterateWord(core, options: o))
        }
        if core.contains("d") && !core.contains("dh") {
            var o = VariantOptions(); o.dAsRetroflex = true
            push(transliterateWord(core, options: o))
        }
        if core.contains("dh") {
            var o = VariantOptions(); o.dhAsAspirated = true
            push(transliterateWord(core, options: o))
        }
        if core.contains("t") && !core.contains("th") {
            var o = VariantOptions(); o.tAsDental = true
            push(transliterateWord(core, options: o))
        }
        if core.contains("ee") {
            var o = VariantOptions(); o.eeAsLongI = true
            push(transliterateWord(core, options: o))
        }
        if core.contains("oo") {
            var o = VariantOptions(); o.ooAsLongU = true
            push(transliterateWord(core, options: o))
        }
        if core.contains("sh") {
            var o = VariantOptions(); o.shAsRetroflex = true
            push(transliterateWord(core, options: o))
        }
        if core.contains("l") {
            var o = VariantOptions(); o.lAsRetroflex = true
            push(transliterateWord(core, options: o))
        }
        if core.contains("n") {
            var o = VariantOptions(); o.nAsRetroflex = true
            push(transliterateWord(core, options: o))
        }
        if core.contains("mb") {
            var o = VariantOptions(); o.mbAsCluster = true
            push(transliterateWord(core, options: o))
        }
        if core.range(of: "r[bcdfghjklmnpqstvwxyz]", options: .regularExpression) != nil {
            var o = VariantOptions(); o.useRepaya = true
            push(transliterateWord(core, options: o))
        }
        if core.contains("ru") {
            var o = VariantOptions(); o.ruAsGataPilla = true
            push(transliterateWord(core, options: o))
        }

        // 5. Common long-ending variant for words ending in single 'a'
        if core.count >= 3 && core.hasSuffix("a") && !core.hasSuffix("aa") && !core.hasSuffix("ae") {
            push(transliterateWord(core + "a", options: VariantOptions()))
        }

        // 6. Prefix dictionary autocomplete
        if lower.count >= 2 && results.count < maxCandidates {
            for key in sortedDictKeys {
                if results.count >= maxCandidates { break }
                if key.hasPrefix(lower) && key != lower, let first = commonDictionary[key]?.first {
                    push(first)
                }
            }
        }

        return Array(results.prefix(maxCandidates))
    }
}
