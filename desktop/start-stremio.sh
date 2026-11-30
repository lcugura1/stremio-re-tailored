#!/bin/bash
# Opens Stremio 5 for macOS with this customised interface instead of the official one.
# Starts the local interface server first when it is not already running.
# The "Stremio Re-Tailored" app made by install.sh runs this script.

PORT=11480
DESKTOP_DIR=$(cd "$(dirname "$0")" && pwd)
REPO=$(dirname "$DESKTOP_DIR")
BUNDLE_ID=com.westbridge.stremio5-mac
ORIGIN="http://127.0.0.1:$PORT/"
# The interface talks to the streaming server through the local server's /server/
# path, on its own origin, so the streaming server's CORS policy can stay as it is
URL="${ORIGIN}#/?streamingServerUrl=http%3A%2F%2F127.0.0.1%3A${PORT}%2Fserver%2F"

# This script usually runs without a terminal, so problems are shown in a dialog
fail() {
    echo "$1" >&2
    /usr/bin/osascript - "$1" >/dev/null 2>&1 <<'APPLESCRIPT'
on run argv
    display alert "Stremio Re-Tailored" message (item 1 of argv) as critical
end run
APPLESCRIPT
    exit 1
}

find_stremio() {
    local candidate
    while IFS= read -r candidate; do
        if [ -x "$candidate/Contents/MacOS/Stremio" ] && [ -x "$candidate/Contents/MacOS/node" ] &&
            [ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$candidate/Contents/Info.plist" 2>/dev/null)" = "$BUNDLE_ID" ]; then
            echo "$candidate"
            return 0
        fi
    done <<CANDIDATES
/Applications/Stremio.app
$HOME/Applications/Stremio.app
$(/usr/bin/mdfind "kMDItemCFBundleIdentifier == '$BUNDLE_ID'" 2>/dev/null)
CANDIDATES
    return 1
}

# Command lines of running Stremio windows (not its node processes)
stremio_processes() {
    /bin/ps -axo command= | grep -F "$SHELL_BINARY" | grep -v grep
}

is_listening() {
    /usr/sbin/lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1
}

STREMIO_APP=$(find_stremio) ||
    fail 'Stremio 5 nije instaliran. Preuzmi ga s https://www.stremio.com/downloads, premjesti u Applications i pokusaj ponovno.'
# Stremio ships its own Node.js runtime, so no separate Node install is needed
NODE="$STREMIO_APP/Contents/MacOS/node"
SHELL_BINARY="$STREMIO_APP/Contents/MacOS/Stremio"

[ -f "$REPO/build/index.html" ] ||
    fail "Nema sucelja u $REPO/build. Ponovno pokreni instalaciju."

if ! is_listening; then
    nohup "$NODE" "$DESKTOP_DIR/serve.js" "$PORT" >/dev/null 2>&1 &
    disown

    # Wait up to 5 seconds for the server to answer before opening Stremio
    for _ in $(seq 1 50); do
        /usr/bin/curl -s -o /dev/null --max-time 1 "$ORIGIN" && break
        /bin/sleep 0.1
    done
fi

# Stremio ignores launch arguments while it is already running, so a copy that is
# open with the official interface has to be closed first
RUNNING=$(stremio_processes)
if [ -n "$RUNNING" ]; then
    if printf '%s\n' "$RUNNING" | grep -qF -- "--webui-url=$ORIGIN"; then
        /usr/bin/open "$STREMIO_APP"
        exit 0
    fi

    # "Odustani" is the cancel button, so choosing it makes osascript fail
    /usr/bin/osascript -e 'display dialog "Stremio je vec otvoren sa sluzbenim suceljem. Zatvoriti ga i otvoriti Stremio Re-Tailored?" with title "Stremio Re-Tailored" buttons {"Odustani", "Zatvori i otvori"} default button 2 cancel button 1' >/dev/null 2>&1 ||
        exit 0

    /usr/bin/osascript -e "quit app id \"$BUNDLE_ID\"" >/dev/null 2>&1
    for _ in $(seq 1 100); do
        stremio_processes >/dev/null || break
        /bin/sleep 0.1
    done
    if stremio_processes >/dev/null; then
        fail 'Stremio se nije zatvorio. Zatvori ga rucno (Stremio -> Quit) i pokusaj ponovno.'
    fi
fi

/usr/bin/open -a "$STREMIO_APP" --args "--webui-url=$URL"
