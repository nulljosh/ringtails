#!/bin/sh
# Gets Godot on a Mac runner and exports one kind of app: sh appstore/godot_mac_ci.sh iOS|macOS
set -e
V=4.7.2; B=https://github.com/godotengine/godot-builds/releases/download/$V-stable; W=$RUNNER_TEMP
curl -fsSL -o "$W/godot.zip" $B/Godot_v$V-stable_macos.universal.zip & curl -fsSL -o "$W/templates.zip" $B/Godot_v$V-stable_export_templates.tpz & wait
T="$HOME/Library/Application Support/Godot/export_templates/$V.stable"; mkdir -p "$T" godot/export/ios
unzip -q "$W/godot.zip" -d "$W"; unzip -qj "$W/templates.zip" "templates/$(echo "$1" | tr A-Z a-z).zip" templates/version.txt -d "$T"
G="$W/Godot.app/Contents/MacOS/Godot"
"$G" --headless --path godot --import >/dev/null 2>&1
if [ "$1" = iOS ]; then OUT=export/ios/Ringtails.ipa; else OUT=export/Ringtails.zip; fi
"$G" --headless --path godot --export-release "$1" $OUT > export.log 2>&1 || true
if grep -E "SCRIPT ERROR|export.*failed" export.log; then exit 1; fi
if [ "$1" = iOS ]; then test -d godot/export/ios/Ringtails.xcodeproj; else test -s godot/$OUT; fi
