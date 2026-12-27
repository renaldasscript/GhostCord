#!/usr/bin/env bash
# GhostCord installer for Linux.
# Downloads the latest release, replaces the old version, prints a banner.
set -eu

REPO="${REPO:-renaldasscript/GhostCord}"
ASSET="GhostCord-linux.tar.gz"
BIN="$HOME/.local/bin/ghostcord"

banner() {
  cat <<'EOF'
   _____ _                   _ _   _____ _____ _   _ 
  |_   _| |                 | | | ____|_   _| |_| (_) 
    | | | |__   ___  __ _ __ | |   | __| __| | | |___  
    | | | '_ \ / _ \/ _` |/ _` || |   | _| |/ _` | __/  
    | | | | | |  __/ (_| | (_| || |___| | (_| | ||___ 
    |_| |_| |_|\___|\__,_|\__,_|_|_____|  \__,_| \__|    
EOF
}

get_latest() {
  curl -s "https://api.github.com/repos/$REPO/releases/latest" \
    | grep -o '"tag_name": *"[^"]*"' | head -1 | sed 's/.*"\(.*\)"/\1/'
}

echo "Looking for the latest GhostCord release..."
TAG=$(get_latest)
if [ -z "$TAG" ]; then
  echo "Could not find a release. Is the repo published?"
  exit 1
fi
echo "Latest release: $TAG"

URL=$(curl -s "https://api.github.com/repos/$REPO/releases/latest" \
  | grep -o '"browser_download_url": *"[^"]*"' | grep "$ASSET" | cut -d'"' -f4)

if [ -z "$URL" ]; then
  echo "Asset $ASSET not found in release $TAG"
  exit 1
fi

echo "Downloading $ASSET..."
TMP=$(mktemp -d)
if command -v curl >/dev/null 2>&1; then
  curl -fsSL "$URL" -o "$TMP/$ASSET"
elif command -v wget >/dev/null 2>&1; then
  wget -qO "$TMP/$ASSET" "$URL"
else
  echo "error: curl or wget is required" >&2
  exit 1
fi
tar -xzf "$TMP/$ASSET" -C "$TMP"

# Kill a running GhostCord so the file can be replaced.
pkill -x ghostcord 2>/dev/null || true

# Remove the old version, then install the new one.
rm -f "$BIN"
install -m 755 "$TMP/GhostCord" "$BIN"

# Record install path so GhostCord can offer startup/autoupdate integration.
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
mkdir -p "$DATA_HOME/ghostcord"
printf '%s
' "$BIN" > "$DATA_HOME/ghostcord/install-path"

echo
banner
echo "GhostCord $TAG installed to $BIN"
echo "Launching GhostCord..."
if command -v nohup >/dev/null 2>&1; then
  nohup "$BIN" >/dev/null 2>&1 & disown 2>/dev/null || true
else
  "$BIN" >/dev/null 2>&1 &
fi
