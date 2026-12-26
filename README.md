# Pencil Sinhala (පැන්සල) for macOS

A native macOS Input Method (`InputMethodKit`) that brings the classic Windows **Pencil (පැන්සල)** Singlish phonetic typing experience to macOS — working seamlessly across **Google Docs**, Chrome, Safari, Microsoft Word, Adobe Photoshop, Notes, Slack, WhatsApp, and every other Mac app.

Built as a **Universal Binary** (Apple Silicon M1/M2/M3/M4 + Intel Macs, macOS 13+). Zero Accessibility permissions required.

## Features
- **Classic Pencil Typing Flow**: Type Singlish naturally (`ayubowan`, `kohomada`, `mama gedara yanawa`), view numbered Sinhala candidates in a floating macOS popup right beneath your cursor, and press `Space` or `Enter` to commit.
- **Works Everywhere**: Uses Apple's official `InputMethodKit` — works in **Google Docs**, Notion, Word, Photoshop, Notes, browsers, and Terminal.
- **Unicode + FM Abhaya (Office Mode)**: Toggle between standard Unicode Sinhala and Wijesekara-based **FM Abhaya / FMDerana** (for Photoshop, Premiere, Word) right from the **`ප`** menu bar icon.
- **Classic Pencil vs. Live Sinhala Preview**: Switch inline preview styles anytime from the menu bar dropdown.
- **Smart Suggestions & Word Learning**: Handles Rakaransaya (`්‍ර`), Yansaya (`්‍ය`), Repaya (`ර්‍`), Sanyaka (`ඟ ඬ ඳ ඹ`), and automatically remembers your preferred candidate spellings.
- **Built-in Settings & Keymap Editor**: Click the **`ප`** menu bar icon → **Settings & Custom Mappings…** to tweak letter defaults (`d`, `D`, `t`, `l`, `ee`, `oo`) or add/edit custom consonant, vowel, and word overrides live — with a built-in preview tester and direct JSON file editing (`~/Library/Application Support/PencilSinhala/custom_mappings.json`).

---

## Install (No Xcode Required)

1. Download **`PencilSinhala-macOS-Universal.zip`** from the [Releases](../../releases) page and unzip it.
2. Open **Terminal** in the unzipped `PencilSinhala-macOS` folder and run:
   ```bash
   ./Install.command
   ```
   *(Or right-click `Install.command` → **Open** to bypass macOS Gatekeeper for unsigned apps.)*
3. Press **`Ctrl + Space`** or **`Globe (🌐)`** to switch to **Pencil Sinhala (ප)**.
   - If it doesn't show up right away, open **System Settings → Keyboard → Text Input → Input Sources → Edit… → `+` → Sinhala → Pencil Sinhala** (or log out and log back in once).

### Build from Source (Developers)
Requires macOS 13+ with Xcode Command Line Tools (`xcode-select --install`):
```bash
git clone https://github.com/JennytheDragon2000/pencil-sinhala-macos.git
cd pencil-sinhala-macos
./Scripts/build.sh
./Scripts/install.sh
```

---

## Controls & Shortcuts
| Key | Action |
| --- | --- |
| `Ctrl + Space` or `🌐` | Switch between English (`ABC`) and **Pencil Sinhala** |
| `Space` or `Enter` | Commit the highlighted Sinhala word |
| `Shift + Space` | Commit the **raw English word + space** without switching keyboards |
| `Shift + Enter` or `Esc` | Commit the **raw English word** (no trailing space) |
| `↑` / `↓` / `←` / `→` / `Tab` | Cycle through alternate Sinhala suggestions |
| `1` – `6` (or click) | Select a numbered suggestion (last option = English; picking it learns it!) |

## Uninstall
Double-click `Uninstall.command` or run:
```bash
pkill -x PencilSinhala || true
rm -rf "$HOME/Library/Input Methods/PencilSinhala.app"
killall TextInputMenuAgent || true
```
