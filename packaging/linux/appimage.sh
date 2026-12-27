#!/bin/sh
# Packs a release build into dist/GhostCord-<version>-linux-<arch>.AppImage with
# its .sha256. Run from the repository root after
# `cargo build --release -p ghostcord`. Needs appimagetool on PATH, or its path
# in APPIMAGETOOL: https://github.com/AppImage/appimagetool/releases
set -eu

version=$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -n 1)
arch=$(uname -m)
case "$arch" in
    x86_64|aarch64) ;;
    *) echo "Unsupported architecture: $arch" >&2; exit 1 ;;
esac
tool=${APPIMAGETOOL:-appimagetool}
if [ ! -x "$tool" ] && ! command -v "$tool" >/dev/null 2>&1; then
    echo "appimagetool is needed (set APPIMAGETOOL or put it on PATH)" >&2
    exit 1
fi
if [ ! -x target/release/ghostcord ]; then
    echo "Build GhostCord first: cargo build --release -p ghostcord" >&2
    exit 1
fi

name="GhostCord-$version-linux-$arch"
stage="dist/$name.AppDir"

rm -rf "$stage"
mkdir -p "$stage/usr/bin" "$stage/usr/share/applications" "$stage/usr/share/icons/hicolor/256x256/apps"
install -m 755 target/release/ghostcord "$stage/usr/bin/ghostcord"
install -m 644 apps/ghostcord/assets/icon-256.png "$stage/ghostcord.png"
install -m 644 apps/ghostcord/assets/icon-256.png "$stage/usr/share/icons/hicolor/256x256/apps/ghostcord.png"
ln -s ghostcord.png "$stage/.DirIcon"
install -m 644 packaging/linux/ghostcord.desktop "$stage/ghostcord.desktop"
install -m 644 packaging/linux/ghostcord.desktop "$stage/usr/share/applications/ghostcord.desktop"

cat > "$stage/AppRun" <<'EOF'
#!/bin/sh
here=$(dirname "$(readlink -f "$0")")
exec "$here/usr/bin/ghostcord" "$@"
EOF
chmod 755 "$stage/AppRun"

ARCH="$arch" "$tool" --no-appstream "$stage" "dist/$name.AppImage"
(cd dist && sha256sum "$name.AppImage" > "$name.AppImage.sha256")
rm -rf "$stage"
echo "dist/$name.AppImage"
