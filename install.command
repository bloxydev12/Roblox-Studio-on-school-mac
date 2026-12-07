APP="$HOME/Applications/Roblox Studio.app"
PLIST="$APP/Contents/Info.plist"
EXE="$APP/Contents/MacOS/Safari"

# Check app exists
if [ ! -d "$APP" ]; then
    echo "ERROR: Roblox Studio.app not found."
    exit 1
fi

# Check executable exists
if [ ! -f "$EXE" ]; then
    echo "ERROR: Safari executable not found."
    exit 1
fi

# Create Info.plist backup
cp "$PLIST" "$PLIST.backup"

# Ensure executable is set correctly
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable Safari" "$PLIST"

# Make executable runnable
chmod +x "$EXE"

# Remove quarantine
xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

# Refresh Launch Services
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP"

# Launch app
open "$APP"
