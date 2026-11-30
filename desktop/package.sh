#!/bin/bash
# Builds the friends' macOS package: dist/stremio-re-tailored-mac-<version>.zip with
# the current production build, the local server, the launcher and the installer.
# Run 'pnpm run build' first. Usage: desktop/package.sh X.Y.Z

set -euo pipefail

VERSION=${1:?Usage: desktop/package.sh X.Y.Z}
DESKTOP_DIR=$(cd "$(dirname "$0")" && pwd)
REPO=$(dirname "$DESKTOP_DIR")
BUILD="$REPO/build"
DIST="$REPO/dist"
NAME="stremio-re-tailored-mac-$VERSION"
STAGING="$DIST/$NAME"
ZIP="$DIST/$NAME.zip"

[ -f "$BUILD/index.html" ] || { echo "No build found in $BUILD. Run 'pnpm run build' first." >&2; exit 1; }

# Scripts and styles sit in a folder named after the commit they were built from
# and are served as immutable, so a build of another commit would be cached wrongly
HEAD=$(git -C "$REPO" rev-parse HEAD)
if [ ! -d "$BUILD/$HEAD" ]; then
    echo "Warning: the build is not from the current commit ($HEAD). Rebuild after committing." >&2
fi

rm -rf "$STAGING" "$ZIP"
mkdir -p "$STAGING/desktop"

# Source maps only help debugging and roughly double the download
/usr/bin/ditto "$BUILD" "$STAGING/build"
find "$STAGING/build" \( -name '*.map' -o -name '.DS_Store' \) -delete

for FILE in serve.js start-stremio.sh install.sh; do
    cp "$DESKTOP_DIR/$FILE" "$STAGING/desktop/"
done
cp "$DESKTOP_DIR/package/mac/Instaliraj.command" "$DESKTOP_DIR/package/mac/PROCITAJ.txt" "$STAGING/"
chmod 755 "$STAGING/Instaliraj.command" "$STAGING/desktop/start-stremio.sh" "$STAGING/desktop/install.sh"

# zip keeps the execute bits, which Archive Utility restores; -X leaves out
# extended attributes and resource forks
(cd "$DIST" && /usr/bin/zip -qrX "$NAME.zip" "$NAME")
rm -rf "$STAGING"

ls -lh "$ZIP"
