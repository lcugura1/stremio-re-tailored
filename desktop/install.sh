#!/bin/bash
# Installs this customised Stremio interface for the current user and adds a
# "Stremio Re-Tailored" app to ~/Applications. Running it again updates the install.
# --reveal shows the new app in Finder. Options for testing:
# --install-dir <dir> --app-dir <dir> --port <port>

set -euo pipefail

INSTALL_DIR="$HOME/Library/Application Support/StremioReTailored"
APP_DIR="$HOME/Applications"
# Port of the interface server to stop before replacing its files
PORT=11480
REVEAL=0

while [ $# -gt 0 ]; do
    case "$1" in
        --install-dir) INSTALL_DIR=$2; shift 2 ;;
        --app-dir) APP_DIR=$2; shift 2 ;;
        --port) PORT=$2; shift 2 ;;
        --reveal) REVEAL=1; shift ;;
        *) echo "Nepoznata opcija: $1" >&2; exit 2 ;;
    esac
done

APP_NAME='Stremio Re-Tailored'
APP_ID=io.github.lcugura1.stremio-re-tailored
APP_PATH="$APP_DIR/$APP_NAME.app"
STREMIO_ID=com.westbridge.stremio5-mac
# Package layout: <root>/build, <root>/desktop/install.sh
SOURCE=$(cd "$(dirname "$0")/.." && pwd)

fail() {
    printf '\nGRESKA: %s\n' "$1" >&2
    exit 1
}

plist_value() {
    /usr/libexec/PlistBuddy -c "Print :$2" "$1/Contents/Info.plist" 2>/dev/null || true
}

find_stremio() {
    local candidate
    while IFS= read -r candidate; do
        if [ -x "$candidate/Contents/MacOS/Stremio" ] && [ -x "$candidate/Contents/MacOS/node" ] &&
            [ "$(plist_value "$candidate" CFBundleIdentifier)" = "$STREMIO_ID" ]; then
            echo "$candidate"
            return 0
        fi
    done <<CANDIDATES
/Applications/Stremio.app
$HOME/Applications/Stremio.app
$(/usr/bin/mdfind "kMDItemCFBundleIdentifier == '$STREMIO_ID'" 2>/dev/null)
CANDIDATES
    return 1
}

STREMIO_APP=$(find_stremio) ||
    fail 'Stremio 5 nije instaliran. Preuzmi ga s https://www.stremio.com/downloads, premjesti u Applications, pokreni ga jednom pa pokreni ovo ponovno.'

[ -f "$SOURCE/build/index.html" ] && [ -f "$SOURCE/desktop/serve.js" ] ||
    fail "Paket je nepotpun: nema mape 'build' pored mape 'desktop'."

# Stop a running copy of the interface server so its files can be replaced,
# but only if it is ours (node running serve.js)
for PID in $(/usr/sbin/lsof -nP -tiTCP:"$PORT" -sTCP:LISTEN 2>/dev/null || true); do
    COMMAND=$(/bin/ps -o command= -p "$PID" || true)
    case "$COMMAND" in
        *node*serve.js*)
            kill "$PID"
            /bin/sleep 0.5
            ;;
        *)
            fail "Port $PORT koristi drugi program ($COMMAND). Zatvori ga pa pokreni instalaciju ponovno."
            ;;
    esac
done

# Only ever replace a folder or app that holds an earlier install of this package
if [ -e "$INSTALL_DIR" ]; then
    [ -f "$INSTALL_DIR/desktop/serve.js" ] ||
        fail "Mapa $INSTALL_DIR vec postoji i nije prethodna instalacija ovog paketa. Nista nije promijenjeno."
fi
if [ -e "$APP_PATH" ] && [ "$(plist_value "$APP_PATH" CFBundleIdentifier)" != "$APP_ID" ]; then
    fail "$APP_PATH vec postoji i nije prethodna instalacija ovog paketa. Nista nije promijenjeno."
fi

rm -rf "$INSTALL_DIR"
mkdir -p "$INSTALL_DIR"
/usr/bin/ditto "$SOURCE/build" "$INSTALL_DIR/build"
/usr/bin/ditto "$SOURCE/desktop" "$INSTALL_DIR/desktop"
chmod +x "$INSTALL_DIR/desktop/start-stremio.sh"

# A small app that runs the launcher, with Stremio's own icon. It is made on this
# Mac rather than downloaded, so Gatekeeper does not hold it back.
rm -rf "$APP_PATH"
mkdir -p "$APP_PATH/Contents/MacOS" "$APP_PATH/Contents/Resources"
cp "$STREMIO_APP/Contents/Resources/$(plist_value "$STREMIO_APP" CFBundleIconFile)" \
    "$APP_PATH/Contents/Resources/AppIcon.icns" 2>/dev/null || true
LAUNCHER="$INSTALL_DIR/desktop/start-stremio.sh"
cat > "$APP_PATH/Contents/MacOS/stremio-re-tailored" <<SCRIPT
#!/bin/bash
exec /bin/bash "$LAUNCHER"
SCRIPT
chmod +x "$APP_PATH/Contents/MacOS/stremio-re-tailored"
cat > "$APP_PATH/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDisplayName</key>
    <string>$APP_NAME</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>
    <string>$APP_ID</string>
    <key>CFBundleExecutable</key>
    <string>stremio-re-tailored</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>10.13</string>
    <!-- Starts Stremio and quits at once, so it never needs a Dock icon -->
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
PLIST

# Files from a downloaded zip carry the "from the internet" mark; clear it for these
/usr/bin/xattr -dr com.apple.quarantine "$INSTALL_DIR" "$APP_PATH" 2>/dev/null || true
# Let Finder and Spotlight pick up the new app and its icon
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP_PATH" >/dev/null 2>&1 || true

echo
echo 'Gotovo!'
echo "Instalirano u: $INSTALL_DIR"
echo "Aplikacija: $APP_PATH"
echo
echo 'Otvaraj Stremio preko aplikacije "Stremio Re-Tailored"'
echo '(Spotlight: Cmd+razmak pa upisi "Re-Tailored", ili je povuci u Dock).'

if [ "$REVEAL" = 1 ]; then
    /usr/bin/open -R "$APP_PATH"
fi
