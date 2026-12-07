
#!/bin/bash
set -e

# =========================
# APP SETTINGS
# =========================

INSTALL_DIR="$HOME/Applications"
APP="$INSTALL_DIR/Safari.app"

WORK_DIR="$(mktemp -d)"
DMG="$WORK_DIR/RobloxStudio.dmg"
VOL="$WORK_DIR/RobloxVolume"

mkdir -p "$INSTALL_DIR"
mkdir -p "$VOL"

cleanup() {
    hdiutil detach "$VOL" -quiet 2>/dev/null || true
    rm -rf "$WORK_DIR"
}
trap cleanup EXIT

echo "Downloading official Roblox Studio..."

curl -fsSL --retry 3 --max-time 300 \
"https://setup.rbxcdn.com/mac/RobloxStudio.dmg" \
-o "$DMG"

echo "Mounting Roblox Studio..."

hdiutil attach -nobrowse -readonly \
-mountpoint "$VOL" "$DMG" >/dev/null

# Find installer
INSTALLER="$(find "$VOL" -maxdepth 1 -type d -name "*.app" -print -quit)"

if [ -z "$INSTALLER" ]; then
    echo "ERROR: Roblox Studio installer not found."
    exit 1
fi

echo "Starting Roblox Studio installer..."

# Open installer
open -W "$INSTALLER" >/dev/null 2>&1 &
INSTALLER_PID=$!

echo "Waiting for Roblox Studio to install..."

# Wait for actual Studio installation
STUDIO_APP=""

for i in $(seq 1 90); do
    for CANDIDATE in \
        "/Applications/RobloxStudio.app" \
        "$HOME/Applications/RobloxStudio.app"
    do
        if [ -d "$CANDIDATE" ] && \
           [ -f "$CANDIDATE/Contents/Info.plist" ]; then

            STUDIO_APP="$CANDIDATE"
            break 2
        fi
    done

    sleep 4
done

if [ -z "$STUDIO_APP" ]; then
    echo "ERROR: Roblox Studio installation was not detected."
    echo "Check whether the installer completed successfully."
    exit 1
fi

echo "Roblox Studio detected!"

# =========================
# COPY APPLICATION
# =========================

echo "Preparing Safari application..."

rm -rf "$APP"

ditto "$STUDIO_APP" "$APP"

PLIST="$APP/Contents/Info.plist"
MACOS_DIR="$APP/Contents/MacOS"

if [ ! -f "$PLIST" ]; then
    echo "ERROR: Info.plist missing."
    exit 1
fi

# =========================
# READ ORIGINAL INFO.PLIST
# =========================

echo "Reading original Roblox Studio Info.plist..."

OLD_EXECUTABLE=$(/usr/libexec/PlistBuddy \
-c "Print :CFBundleExecutable" "$PLIST")

echo "Original executable: $OLD_EXECUTABLE"

OLD_EXE="$MACOS_DIR/$OLD_EXECUTABLE"
NEW_EXE="$MACOS_DIR/Safari"

if [ ! -f "$OLD_EXE" ]; then
    echo "ERROR: Original Studio executable not found:"
    echo "$OLD_EXE"
    exit 1
fi

# Remove original signature before modifying app
codesign --remove-signature "$APP" 2>/dev/null || true

# =========================
# EXECUTABLE PATCH
# =========================

echo "Renaming Roblox Studio executable to Safari..."

if [ "$OLD_EXECUTABLE" != "Safari" ]; then
    mv "$OLD_EXE" "$NEW_EXE"
fi

chmod +x "$NEW_EXE"

# =========================
# INFO.PLIST PATCH
# =========================

echo "Editing Roblox Studio Info.plist..."

set_key() {
    KEY="$1"
    VALUE="$2"

    /usr/libexec/PlistBuddy \
    -c "Set :$KEY $VALUE" "$PLIST" 2>/dev/null || \
    /usr/libexec/PlistBuddy \
    -c "Add :$KEY string $VALUE" "$PLIST"
}

# Safari identity
set_key "CFBundleExecutable" "Safari"
set_key "CFBundleIdentifier" "com.jamfsoftware.safari.mac"
set_key "CFBundleName" "Safari"
set_key "CFBundleDisplayName" "Safari"

# Roblox Studio settings from your supplied plist
set_key "ATSApplicationFontsPath" "StudioFonts/"
set_key "CFBundlePackageType" "APPL"
set_key "CFBundleDevelopmentRegion" "en"
set_key "CFBundleInfoDictionaryVersion" "6.0"
set_key "CFBundleSignature" "????"

set_key "NSCameraUsageDescription" \
"Roblox needs access to your camera for beta features."

set_key "NSMicrophoneUsageDescription" \
"Roblox needs access to your microphone to chat with voice."

set_key "NSDocumentsFolderUsageDescription" \
"Roblox Studio needs access to your Documents folder to store settings, plugins, and other data."

set_key "RbxBaseUrl" "http://www.roblox.com/"

# Preserve existing Roblox Studio:
# - CFBundleDocumentTypes
# - CFBundleURLTypes
# - UTExportedTypeDeclarations
# - Roblox Studio version information
# - Studio fonts and resources
# - Camera and microphone permissions

# Verify important Studio metadata
for KEY in CFBundleDocumentTypes CFBundleURLTypes UTExportedTypeDeclarations; do
    if ! /usr/libexec/PlistBuddy -c "Print :$KEY" "$PLIST" >/dev/null 2>&1; then
        echo "WARNING: Original Studio key missing: $KEY"
    fi
done

# =========================
# QUARANTINE REMOVAL
# =========================

echo "Removing quarantine..."

xattr -r -d com.apple.quarantine "$APP" 2>/dev/null || true

# =========================
# CODE SIGNING
# =========================

echo "Signing Safari..."

codesign --deep --force --sign - "$APP"

echo "Verifying signature..."

codesign --verify --deep --strict "$APP"

# =========================
# DOCK INSTALLATION
# =========================

echo "Adding Safari to Dock..."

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
# FINAL VERIFICATION
# =========================

echo ""
echo "Checking final Info.plist..."

/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$PLIST"
/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$PLIST"
/usr/libexec/PlistBuddy -c "Print :CFBundleName" "$PLIST"

echo ""
echo "================================"
echo "       INSTALLATION DONE"
echo "================================"
echo "Application: $APP"
echo "Executable: Safari"
echo "Bundle ID: com.jamfsoftware.safari.mac"
echo ""

# Open Safari
open "$APP"
