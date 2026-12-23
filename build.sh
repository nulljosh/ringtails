#!/bin/sh
# Builds Ringtails.app (Apple silicon and Intel) and runs the self-check.
set -e; cd "$(dirname "$0")"; A=build/Ringtails.app/Contents; rm -rf build; mkdir -p $A/MacOS $A/Resources build/i.iconset
for a in arm64 x86_64; do swiftc -O -swift-version 5 -target $a-apple-macos14 *.swift -o build/$a; done
lipo -create build/arm64 build/x86_64 -output $A/MacOS/Ringtails
$A/MacOS/Ringtails --test; $A/MacOS/Ringtails --qa; $A/MacOS/Ringtails --icon build/i.png
for s in 16 32 128 256 512; do sips -z $s $s build/i.png --out build/i.iconset/icon_${s}x$s.png >/dev/null; sips -z $((s*2)) $((s*2)) build/i.png --out build/i.iconset/icon_${s}x$s@2x.png >/dev/null; done
iconutil -c icns build/i.iconset -o $A/Resources/icon.icns
cat > $A/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleName</key><string>Ringtails</string><key>CFBundleIdentifier</key><string>com.jaybulb.ringtails</string><key>CFBundleExecutable</key><string>Ringtails</string><key>CFBundleIconFile</key><string>icon</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>0.2</string><key>CFBundleVersion</key><string>1</string><key>LSMinimumSystemVersion</key><string>14.0</string><key>NSHighResolutionCapable</key><true/><key>LSApplicationCategoryType</key><string>public.app-category.games</string></dict></plist>
P
codesign --force -s - build/Ringtails.app; rm -rf build/arm64 build/x86_64 build/i.*
