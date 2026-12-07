
#!/bin/bash

set -e

APP_NAME="Roblox Studio.app"
INSTALL_DIR="$HOME/Applications"
WORK_DIR="$HOME/Downloads/RobloxStudioInstall"
ZIP="$WORK_DIR/RobloxStudio.zip"
APP="$INSTALL_DIR/$APP_NAME"
PLIST="$APP/Contents/Info.plist"
EXE="$APP/Contents/MacOS/Safari"

FILE_ID="1k-1iVlCwM-Q0FF8iueyVPi9a5jJismLd"
DOWNLOAD_URL="https://drive.usercontent.google.com/download?id=$FILE_ID&export=download&confirm=t"

echo "Downloading Roblox Studio..."

mkdir -p "$WORK_DIR"
mkdir -p "$INSTALL_DIR"

curl -fL "$DOWNLOAD_URL" -o "$ZIP"

# Verify ZIP file
if ! unzip -tq "$ZIP" >/dev/null; then
    echo "ERROR: Downloaded file is not a valid ZIP."
    exit 1
fi

echo "Extracting Roblox Studio..."

mkdir -p "$WORK_DIR/Extracted"
ditto -x -k "$ZIP" "$WORK_DIR/Extracted"

# Find application
SOURCE_APP=$(find "$WORK_DIR/Extracted" -type d -name "$APP_NAME" -print -quit)

if [ -z "$SOURCE_APP" ]; then
    echo "ERROR: Roblox Studio.app was not found inside ZIP."
    exit 1
fi

echo "Installing Roblox Studio..."

# Replace existing installation
rm -rf "$APP"
ditto "$SOURCE_APP" "$APP"

# Verify executable
if [ ! -f "$EXE" ]; then
    echo "ERROR: Safari executable not found."
    exit 1
fi

# Configure Info.plist
/usr/libexec/PlistBuddy \
-c "Set :CFBundleExecutable Safari" "$PLIST"

# Fix executable permissions
chmod +x "$EXE"

# Remove quarantine
xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

# Register application
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP"

echo "Installation complete!"

# Launch Roblox Studio
open "$APP"
