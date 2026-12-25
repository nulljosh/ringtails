#!/bin/sh
# Plays the self-playing Android build on a phone or emulator, takes pictures, and fails if the game stood still.
mkdir -p look
adb install -r godot/export/android/demo.apk || exit 1
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global hide_error_dialogs 1
sleep 60 # a phone that has just started sets its theme, and that restarts whatever is open
adb shell am force-stop com.google.android.apps.nexuslauncher # it freezes on slow machines, and its warning would cover the game
adb logcat -c
adb shell monkey -p "$ID" -c android.intent.category.LAUNCHER 1 > /dev/null
for i in 1 2 3 4; do sleep 25; adb exec-out screencap -p > "look/$i.png"; done
adb logcat -d > look/all.log
grep -iE "godot|DEMO|AndroidRuntime" look/all.log > look/game.log
tail -40 look/game.log
adb shell pidof "$ID" || { echo "the game isn't running any more"; exit 1; }
if grep -E "SCRIPT ERROR|SHADER ERROR|FATAL EXCEPTION" look/game.log; then exit 1; fi
sh appstore/clock_moved.sh look/game.log
