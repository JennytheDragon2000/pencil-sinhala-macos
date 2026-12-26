#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/PencilSinhala.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RES_DIR="$CONTENTS_DIR/Resources"
DIST_DIR="$BUILD_DIR/PencilSinhala-macOS"
ZIP_PATH="$BUILD_DIR/PencilSinhala-macOS-Universal.zip"

mkdir -p "$BUILD_DIR" /tmp/pencil-swift-cache
export CLANG_MODULE_CACHE_PATH="/tmp/pencil-swift-cache"

echo "==> Running Swift unit tests..."
swiftc \
  -O \
  -module-cache-path /tmp/pencil-swift-cache \
  "$ROOT_DIR/Sources/SinhalaEngine.swift" \
  "$ROOT_DIR/Sources/FMConverter.swift" \
  "$ROOT_DIR/Tests/EngineTests.swift" \
  -o "$BUILD_DIR/run_tests"
"$BUILD_DIR/run_tests"

echo "==> Generating Retina macOS template menu bar icon (PencilSinhala.tiff)..."
swift -module-cache-path /tmp/pencil-swift-cache - "$BUILD_DIR" <<'SWIFT'
import Cocoa
import CoreText

let buildDir = CommandLine.arguments[1]

func renderIcon(pixelSize: Int, outPath: String) throws {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .calibratedRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        fatalError("Could not allocate bitmap")
    }
    rep.size = NSSize(width: 16, height: 16)

    NSGraphicsContext.saveGraphicsState()
    guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else {
        fatalError("Could not create graphics context")
    }
    NSGraphicsContext.current = ctx
    ctx.shouldAntialias = true
    ctx.imageInterpolation = .high

    NSColor.clear.setFill()
    NSRect(x: 0, y: 0, width: 16, height: 16).fill()

    let badgeRect = NSRect(x: 0.5, y: 1.5, width: 15.0, height: 13.0)
    let badgePath = NSBezierPath(roundedRect: badgeRect, xRadius: 2.8, yRadius: 2.8)
    NSColor.black.setFill()
    badgePath.fill()

    ctx.compositingOperation = .destinationOut

    let font = NSFont(name: "SinhalaSangamMN-Bold", size: 11.5)
        ?? NSFont(name: "SinhalaSangamMN", size: 11.5)
        ?? NSFont.systemFont(ofSize: 11.5, weight: .bold)

    let attrStr = NSAttributedString(
        string: "ප",
        attributes: [.font: font, .foregroundColor: NSColor.black]
    )
    let line = CTLineCreateWithAttributedString(attrStr)
    let cgCtx = ctx.cgContext
    let inkBounds = CTLineGetImageBounds(line, cgCtx)
    cgCtx.textPosition = CGPoint(x: badgeRect.midX - inkBounds.midX, y: badgeRect.midY - inkBounds.midY)
    CTLineDraw(line, cgCtx)

    NSGraphicsContext.restoreGraphicsState()

    guard let pngData = rep.representation(using: .png, properties: [:]) else {
        fatalError("Could not encode PNG")
    }
    try pngData.write(to: URL(fileURLWithPath: outPath))
}

try renderIcon(pixelSize: 16, outPath: "\(buildDir)/PencilSinhala.png")
try renderIcon(pixelSize: 32, outPath: "\(buildDir)/PencilSinhala@2x.png")
SWIFT

tiffutil -cathidpicheck \
  "$BUILD_DIR/PencilSinhala.png" \
  "$BUILD_DIR/PencilSinhala@2x.png" \
  -out "$ROOT_DIR/Resources/PencilSinhala.tiff"

APP_SOURCES=(
  "$ROOT_DIR/Sources/Preferences.swift"
  "$ROOT_DIR/Sources/SinhalaEngine.swift"
  "$ROOT_DIR/Sources/FMConverter.swift"
  "$ROOT_DIR/Sources/CandidatePanel.swift"
  "$ROOT_DIR/Sources/SettingsWindow.swift"
  "$ROOT_DIR/Sources/InputController.swift"
  "$ROOT_DIR/Sources/main.swift"
)

echo "==> Compiling PencilSinhala (arm64 — Apple Silicon)..."
swiftc \
  -O \
  -target arm64-apple-macosx13.0 \
  -module-cache-path /tmp/pencil-swift-cache \
  -framework Cocoa \
  -framework InputMethodKit \
  -framework Carbon \
  "${APP_SOURCES[@]}" \
  -o "$BUILD_DIR/PencilSinhala-arm64"

echo "==> Compiling PencilSinhala (x86_64 — Intel Mac)..."
swiftc \
  -O \
  -target x86_64-apple-macosx13.0 \
  -module-cache-path /tmp/pencil-swift-cache \
  -framework Cocoa \
  -framework InputMethodKit \
  -framework Carbon \
  "${APP_SOURCES[@]}" \
  -o "$BUILD_DIR/PencilSinhala-x86_64"

echo "==> Compiling PencilSinhalaRegister helper (Universal)..."
swiftc \
  -O \
  -target arm64-apple-macosx13.0 \
  -module-cache-path /tmp/pencil-swift-cache \
  -framework Foundation \
  -framework Carbon \
  "$ROOT_DIR/Sources/RegisterHelper.swift" \
  -o "$BUILD_DIR/PencilSinhalaRegister-arm64"

swiftc \
  -O \
  -target x86_64-apple-macosx13.0 \
  -module-cache-path /tmp/pencil-swift-cache \
  -framework Foundation \
  -framework Carbon \
  "$ROOT_DIR/Sources/RegisterHelper.swift" \
  -o "$BUILD_DIR/PencilSinhalaRegister-x86_64"

echo "==> Assembling Universal PencilSinhala.app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RES_DIR"

lipo -create \
  "$BUILD_DIR/PencilSinhala-arm64" \
  "$BUILD_DIR/PencilSinhala-x86_64" \
  -output "$MACOS_DIR/PencilSinhala"

lipo -create \
  "$BUILD_DIR/PencilSinhalaRegister-arm64" \
  "$BUILD_DIR/PencilSinhalaRegister-x86_64" \
  -output "$MACOS_DIR/PencilSinhalaRegister"

chmod +x "$MACOS_DIR/PencilSinhala" "$MACOS_DIR/PencilSinhalaRegister"

cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$ROOT_DIR/Resources/PencilSinhala.tiff" "$RES_DIR/PencilSinhala.tiff"

echo "==> Ad-hoc code signing Universal bundle..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> Packaging shareable release zip..."
rm -rf "$DIST_DIR" "$ZIP_PATH"
mkdir -p "$DIST_DIR"
cp -R "$APP_BUNDLE" "$DIST_DIR/PencilSinhala.app"

cat > "$DIST_DIR/Install.command" <<'INSTALLER'
#!/bin/zsh
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
APP_SRC="$DIR/PencilSinhala.app"
DEST_DIR="$HOME/Library/Input Methods"
APP_DEST="$DEST_DIR/PencilSinhala.app"

echo "=========================================="
echo "  Installing Pencil Sinhala (පැන්සල)..."
echo "=========================================="
echo ""

pkill -x PencilSinhala 2>/dev/null || true

mkdir -p "$DEST_DIR"
rm -rf "$APP_DEST"
cp -R "$APP_SRC" "$APP_DEST"

# Remove macOS download quarantine attribute so Gatekeeper allows it cleanly
xattr -cr "$APP_DEST" 2>/dev/null || true

# Register & enable input source (no Xcode needed!)
"$APP_DEST/Contents/MacOS/PencilSinhalaRegister" "$APP_DEST"
killall TextInputMenuAgent 2>/dev/null || true

echo ""
echo "Installed successfully!"
echo ""
echo "How to use:"
echo "  1. Press Ctrl+Space or Globe (🌐) to switch to Pencil Sinhala (ප)."
echo "  2. If you don't see it immediately, open:"
echo "     System Settings > Keyboard > Text Input > Input Sources > Edit > + > Sinhala > Pencil Sinhala"
echo "     (or log out and log back in once)."
echo ""
echo "You can close this window now."
INSTALLER

cat > "$DIST_DIR/Uninstall.command" <<'UNINSTALLER'
#!/bin/zsh
set -euo pipefail
pkill -x PencilSinhala 2>/dev/null || true
rm -rf "$HOME/Library/Input Methods/PencilSinhala.app"
killall TextInputMenuAgent 2>/dev/null || true
echo "Pencil Sinhala has been uninstalled."
UNINSTALLER

chmod +x "$DIST_DIR/Install.command" "$DIST_DIR/Uninstall.command"
cp "$ROOT_DIR/README.md" "$DIST_DIR/README.md"

(cd "$BUILD_DIR" && zip -r -q "$ZIP_PATH" "PencilSinhala-macOS")

echo "==> Universal Binary verified:"
file "$MACOS_DIR/PencilSinhala"
echo "==> Release zip created: $ZIP_PATH"
