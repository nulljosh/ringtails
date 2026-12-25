#!/bin/bash
# Signs the Mac app from a Party run with the Developer ID, has Apple check it, and packs it for a GitHub release:
#   sh tools/release_mac.sh Ringtails.zip out-folder
# Needs ~/.appstoreconnect/devid (devid.p12 and its .pass) and `asc` signed in. It doesn't publish anything.
set -euo pipefail
ZIP=$(cd "$(dirname "$1")" && pwd)/$(basename "$1"); OUT=$(mkdir -p "$2" && cd "$2" && pwd); ID_DIR=${ID_DIR:-$HOME/.appstoreconnect/devid}
WORK=$(mktemp -d); KC="$WORK/none"; KP=$(uuidgen); APP="$WORK/Ringtails.app"
BEFORE=$(security list-keychains -d user | tr -d '" ')
cleanup() { security list-keychains -d user -s $BEFORE; security delete-keychain "$KC" 2>/dev/null || true; rm -rf "${WORK:?}"; }
trap cleanup EXIT
keys() { # on macOS 13 a new keychain often can't find Apple's chain, so each is tried on a small file first
  security list-keychains -d user -s $BEFORE; security delete-keychain "$KC" 2>/dev/null || true
  KC="$WORK/sign$(uuidgen).keychain-db"
  security create-keychain -p "$KP" "$KC"; security unlock-keychain -p "$KP" "$KC"; security set-keychain-settings "$KC"
  security import "$ID_DIR/devid.p12" -k "$KC" -P "$(cat "$ID_DIR/devid.p12.pass")" -T /usr/bin/codesign > /dev/null
  [ -f "$ID_DIR/g2.cer" ] && security import "$ID_DIR/g2.cer" -k "$KC" > /dev/null 2>&1 || true
  security set-key-partition-list -S apple-tool:,apple: -s -k "$KP" "$KC" > /dev/null
  security list-keychains -d user -s "$KC" $BEFORE
  security verify-cert -c "$ID_DIR/devid.cer" > /dev/null 2>&1 || true
  WHO=$(security find-identity -v -p codesigning "$KC" | awk '/Developer ID Application/ {print $2; exit}')
  [ -n "$WHO" ] && cp /bin/ls "$WORK/try" && codesign --force -s "$WHO" "$WORK/try" 2> /dev/null
}
for n in 1 2 3 4 5 6 7 8 9 10; do keys && break; [ $n = 10 ] && { echo "codesign can't use the certificate"; exit 1; }; sleep 15; done
echo "keychain ready after $n"
ditto -x -k "$ZIP" "$WORK"
[ "$(lipo -archs "$APP/Contents/MacOS/Ringtails" | tr ' ' '\n' | sort | xargs)" = "arm64 x86_64" ] || { echo "not for every Mac"; exit 1; }
codesign --force --options runtime --timestamp --preserve-metadata=entitlements -s "$WHO" "$APP"
codesign --verify --deep --strict "$APP"
echo "signed $(defaults read "$APP/Contents/Info.plist" CFBundleShortVersionString)"
ditto -c -k --keepParent "$APP" "$WORK/send.zip"
asc notarization submit --file "$WORK/send.zip" --wait --output json > "$WORK/notary.json" || true
grep -q Accepted "$WORK/notary.json" || { cat "$WORK/notary.json"; echo "Apple didn't accept it"; exit 1; }
xcrun stapler staple -q "$APP"
spctl -a -t exec -v "$APP"
ditto -c -k --keepParent "$APP" "$OUT/Ringtails-mac.zip"
echo "ready: $OUT/Ringtails-mac.zip"
