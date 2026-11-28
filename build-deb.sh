#!/bin/sh
# Build the GlitchCam .deb for the CardputerZero Store.
#   ./build-deb.sh            -> build/glitchcam_<version>_all.deb
# Needs dpkg-deb and python3 (run it on the device, or any Debian/WSL box).
# The version comes from app-builder.json; bump it there before each release.
set -eu

SRC="$(dirname "$(readlink -f "$0")")"
cd "$SRC"

PKG=glitchcam
VERSION=$(python3 -c 'import json; print(json.load(open("app-builder.json"))["version"])')
DEB="build/${PKG}_${VERSION}_all.deb"

ROOT=build/root
rm -rf "$ROOT"
APPS=$ROOT/usr/share/APPLaunch
DEST=$APPS/apps/$PKG
mkdir -p "$ROOT/DEBIAN" "$DEST/fonts" "$APPS/bin" "$APPS/applications" "$APPS/share/images"

install -m 0755 glitchcam.py run-glitchcam.sh h264mosh.py clipenc.py "$DEST/"
install -m 0644 glitch.py sensorbend.py icon.png splash.rgb565 README.md LICENSE "$DEST/"
install -m 0644 fonts/* "$DEST/fonts/"
ln -s ../apps/$PKG/run-glitchcam.sh "$APPS/bin/$PKG"
install -m 0644 icon.png "$APPS/share/images/$PKG.png"
install -m 0644 glitchcam.desktop "$APPS/applications/$PKG.desktop"

SIZE=$(du -sk "$ROOT/usr" | cut -f1)
cat >"$ROOT/DEBIAN/control" <<EOF
Package: $PKG
Version: $VERSION
Architecture: all
Maintainer: Michael Epstein <245050447+Eppy-xDYS@users.noreply.github.com>
Installed-Size: $SIZE
Depends: python3, python3-picamera2, python3-numpy, python3-pil, python3-evdev, ffmpeg
Section: graphics
Priority: optional
Homepage: https://github.com/Eppy-xDYS/glitchcam
Description: Glitch camera for the M5Stack CardputerZero
 Decodes the IMX219's raw Bayer frames wrong on purpose: bad stride, wrong
 bit depth, wrong Bayer order, emulated bent ADC wires, flipped JPEG bytes
 and H.264 with the keyframes cut. Optionally bends the sensor's registers
 over I2C. Photos and clips go to ~/Pictures/GlitchCam.
EOF

cat >"$ROOT/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
# The app runs as the normal user and can't write __pycache__ here.
python3 -m compileall -q /usr/share/APPLaunch/apps/glitchcam >/dev/null 2>&1 || true
exit 0
EOF

cat >"$ROOT/DEBIAN/prerm" <<'EOF'
#!/bin/sh
set -e
pkill -f /usr/share/APPLaunch/apps/glitchcam/glitchcam.py 2>/dev/null || true
rm -rf /usr/share/APPLaunch/apps/glitchcam/__pycache__
exit 0
EOF
chmod 0755 "$ROOT/DEBIAN/postinst" "$ROOT/DEBIAN/prerm"
find "$ROOT" -type d -exec chmod 0755 {} +  # don't inherit a group-writable umask

dpkg-deb --root-owner-group --build "$ROOT" "$DEB"
rm -rf "$ROOT"
echo "built $DEB"
