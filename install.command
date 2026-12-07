
#!/bin/bash
set -e

# App settings
APP="$HOME/Applications/Safari.app"
INSTALL_DIR="$HOME/Applications"
WORK_DIR="$(mktemp -d)"
ZIP="$WORK_DIR/Safari.app.zip"
EXTRACT="$WORK_DIR/Extracted"

# Dropbox direct download link
DOWNLOAD_URL="https://www.dropbox.com/scl/fi/1clrlbuvrifmt9c1e0cf7/Safari.app.zip?rlkey=bveo581c62vtsxzew4x77nb1u&dl=1"

echo "Downloading Safari app assets..."

mkdir -p "$INSTALL_DIR"
mkdir -p "$EXTRACT"

# Download complete ZIP
curl -fL "$DOWNLOAD_URL" -o "$ZIP"

# Verify ZIP
if ! unzip -tq "$ZIP" >/dev/null; then
    echo "ERROR: Invalid ZIP download."
    exit 1
fi

echo "Extracting Safari app assets..."

ditto -x -k "$ZIP" "$EXTRACT"

# Find Safari.app inside ZIP
SOURCE_APP="$(find "$EXTRACT" -type d -name "Safari.app" -print -quit)"

if [ -z "$SOURCE_APP" ]; then
    echo "ERROR: Safari.app not found inside ZIP."
    exit 1
fi

echo "Installing Safari..."

# Remove previous installation
rm -rf "$APP"

# Copy all app assets
ditto "$SOURCE_APP" "$APP"

PLIST="$APP/Contents/Info.plist"
EXE="$APP/Contents/MacOS/Safari"

# Verify Info.plist
if [ ! -f "$PLIST" ]; then
    echo "ERROR: Info.plist missing."
    exit 1
fi

# Verify executable
if [ ! -f "$EXE" ]; then
    echo "ERROR: Safari executable missing."
    exit 1
fi

echo "Updating Info.plist..."

# Set executable name
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable Safari" "$PLIST"

# Set bundle identifier
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.jamfsoftware.safari.mac" "$PLIST"

# Make executable runnable
chmod +x "$EXE"

# Remove quarantine
xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

# Refresh Launch Services
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP"

# Verify plist changes
echo ""
echo "Safari Info.plist:"
/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$PLIST"
/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$PLIST"

# Cleanup
rm -rf "$WORK_DIR"

echo ""
echo "Safari installation complete!"

# Open application
open "$APP"
