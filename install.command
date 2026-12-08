
#!/bin/bash
set -e

# =========================
# APP SETTINGS
# =========================

INSTALL_DIR="$HOME/Applications"
APP="$INSTALL_DIR/Self Service.app"

WORK_DIR="$(mktemp -d)"
ZIP="$WORK_DIR/Self-Service.app.zip"
EXTRACT_DIR="$WORK_DIR/Extracted"

DOWNLOAD_URL="https://www.dropbox.com/scl/fi/5k4g74nt5pvh3whs96apm/Self-Service.app.zip?rlkey=qj1tiyh9kmcidgbr4l2ykjzg2&dl=1"

mkdir -p "$INSTALL_DIR"
mkdir -p "$EXTRACT_DIR"

cleanup() {
    rm -rf "$WORK_DIR"
}
trap cleanup EXIT

# =========================
# DOWNLOAD
# =========================

echo "Downloading Self Service..."

curl -fL --retry 3 --max-time 900 \
    "$DOWNLOAD_URL" \
    -o "$ZIP"

# =========================
# EXTRACT
# =========================

echo "Extracting Self Service..."

ditto -x -k "$ZIP" "$EXTRACT_DIR"

SOURCE_APP="$(find "$EXTRACT_DIR" -type d -name "*.app" -prune -print -quit)"

if [ -z "$SOURCE_APP" ]; then
    echo "ERROR: Self Service application not found in ZIP."
    exit 1
fi

# =========================
# INSTALL APPLICATION
# =========================

echo "Installing Self Service..."

rm -rf "$APP"

ditto "$SOURCE_APP" "$APP"

PLIST="$APP/Contents/Info.plist"
MACOS_DIR="$APP/Contents/MacOS"

if [ ! -f "$PLIST" ]; then
    echo "ERROR: Info.plist missing."
    exit 1
fi

# =========================
# EXECUTABLE
# =========================

echo "Configuring executable..."

OLD_EXECUTABLE=$(/usr/libexec/PlistBuddy \
    -c "Print :CFBundleExecutable" "$PLIST")

OLD_EXE="$MACOS_DIR/$OLD_EXECUTABLE"
NEW_EXE="$MACOS_DIR/Self Service"

if [ ! -f "$OLD_EXE" ]; then
    echo "ERROR: Original executable not found: $OLD_EXE"
    exit 1
fi

if [ "$OLD_EXECUTABLE" != "Self Service" ]; then
    if [ -e "$NEW_EXE" ]; then
        echo "ERROR: Self Service executable already exists."
        exit 1
    fi

    mv "$OLD_EXE" "$NEW_EXE"
fi

chmod +x "$NEW_EXE"

# =========================
# INFO.PLIST
# =========================

echo "Updating Self Service Info.plist..."

set_key() {
    KEY="$1"
    VALUE="$2"

    /usr/libexec/PlistBuddy \
        -c "Set :$KEY '$VALUE'" "$PLIST" 2>/dev/null || \
    /usr/libexec/PlistBuddy \
        -c "Add :$KEY string '$VALUE'" "$PLIST"
}

set_key "CFBundleExecutable" "Self Service"
set_key "CFBundleIdentifier" "com.jamfsoftware.selfservice"
set_key "CFBundleName" "Self Service"
set_key "CFBundleDisplayName" "Self Service"
set_key "CFBundlePackageType" "APPL"
set_key "CFBundleDevelopmentRegion" "en"
set_key "CFBundleInfoDictionaryVersion" "6.0"
set_key "CFBundleSignature" "????"

# =========================
# REMOVE QUARANTINE
# =========================

echo "Removing quarantine..."

xattr -r -d com.apple.quarantine "$APP" 2>/dev/null || true

# =========================
# AD-HOC CODE SIGNING
# =========================

echo "Signing Self Service..."

codesign --deep --force --sign - "$APP"

# =========================
# FINAL VERIFICATION
# =========================

echo ""
echo "Checking final Info.plist..."

/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$PLIST"
/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$PLIST"
/usr/libexec/PlistBuddy -c "Print :CFBundleName" "$PLIST"

if [ ! -x "$NEW_EXE" ]; then
    echo "ERROR: Self Service executable is missing or not executable."
    exit 1
fi

echo ""
echo "Verifying code signature..."

codesign --verify --deep --strict --verbose=2 "$APP"

echo ""
echo "================================"
echo "     INSTALLATION COMPLETE"
echo "================================"
echo "Application: $APP"
echo "Executable: Self Service"
echo "Bundle ID: com.jamfsoftware.selfservice"
echo ""

# =========================
# DOCK
# =========================

echo "Adding Self Service to Dock..."

defaults write com.apple.dock persistent-apps -array-add \
"<dict>
    <key>tile-data</key>
    <dict>
        <key>file-data</key>
        <dict>
            <key>_CFURLString</key>
            <string>$APP</string>
            <key>_CFURLStringType</key>
            <integer>0</integer>
        </dict>
    </dict>
</dict>"

killall Dock 2>/dev/null || true

# =========================
# OPEN APPLICATION
# =========================

echo "Opening Self Service..."

open "$APP"
