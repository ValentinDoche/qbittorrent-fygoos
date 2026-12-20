#!/bin/bash
# Build qbittorrent-nox.fpk, one package for ARM64 and x86-64:
#   1. download the static qbittorrent-nox builds (userdocs/qbittorrent-nox-static)
#      matching package/manifest's version, checked against the SHA-256 that
#      GitHub publishes for each asset, and qBittorrent's license notice,
#   2. compile the shared gateway (gateway-fygoos, pinned in src/go.mod),
#   3. pack with fnpack, then fix file modes (fnpack on Windows packs scripts
#      as 0666).
#   FNPACK=/path/to/fnpack ./build.sh   ->  dist/qbittorrent-nox.fpk
set -e
cd "$(dirname "$0")"
FNPACK="${FNPACK:-fnpack}"
FNPACK="$(command -v "$FNPACK" || realpath "$FNPACK")"

# userdocs tags each build with the libtorrent version too.
LIBTORRENT_VERSION=2.1.3
VERSION="$(sed -n 's/^version=//p' package/manifest | cut -d- -f1)"
TAG="release-${VERSION}_v${LIBTORRENT_VERSION}"
CACHE=".cache/$VERSION"
# qBittorrent's license notice, from its release tag (not in the static builds).
COPYING_URL="https://raw.githubusercontent.com/qbittorrent/qBittorrent/release-$VERSION/COPYING"
COPYING_SHA256=e675cd856f9817474455200ba7e6f5b7cc42d6598a5eecbbbdaa0e6fd304d6b7
mkdir -p "$CACHE" dist

[ -f "$CACHE/release.json" ] || curl -fsSL \
  "https://api.github.com/repos/userdocs/qbittorrent-nox-static/releases/tags/$TAG" -o "$CACHE/release.json"

rm -rf package/app/bin package/app/licenses
mkdir -p package/app/bin package/app/licenses
for pair in aarch64:arm64 x86_64:amd64; do
  upstream="${pair%%:*}" arch="${pair##*:}"
  file="$upstream-qbittorrent-nox"

  if [ ! -f "$CACHE/$file" ]; then
    curl -fsSL "https://github.com/userdocs/qbittorrent-nox-static/releases/download/$TAG/$file" -o "$CACHE/$file.part"
    mv "$CACHE/$file.part" "$CACHE/$file"
  fi
  digest="$(python -I - "$CACHE/release.json" "$file" <<'PY'
import json, sys
for a in json.load(open(sys.argv[1]))["assets"]:
    if a["name"] == sys.argv[2]:
        print(a["digest"].split(":", 1)[1])
PY
)"
  [ -n "$digest" ] || { echo "No digest for $file" >&2; exit 1; }
  echo "$digest  $CACHE/$file" | sha256sum -c --quiet -
  cp "$CACHE/$file" "package/app/bin/qbittorrent-$arch"

  (cd src && CGO_ENABLED=0 GOOS=linux GOARCH=$arch \
    go build -trimpath -ldflags="-s -w" -o "../package/app/bin/gateway-$arch" \
    github.com/ValentinDoche/gateway-fygoos/cmd/gateway)
done

[ -f "$CACHE/COPYING" ] || curl -fsSL "$COPYING_URL" -o "$CACHE/COPYING"
echo "$COPYING_SHA256  $CACHE/COPYING" | sha256sum -c --quiet -
cp "$CACHE/COPYING" package/app/licenses/qBittorrent-COPYING

(cd package && "$FNPACK" build --nosign)
mv package/*.fpk dist/qbittorrent-nox.fpk
python -I tools/fixperms.py dist/qbittorrent-nox.fpk
echo "Built dist/qbittorrent-nox.fpk (qBittorrent $VERSION, libtorrent $LIBTORRENT_VERSION)"
