#!/bin/sh
# site/build.sh trailer.mp4 web-build-folder guide.mp4: cuts the pictures out of the trailer and packs the browser game.
set -e
T=$1; W=$2; G=$3; cd "$(dirname "$0")/public"
mkdir -p media play
cp ../../godot/icon.svg icon.svg; cp ../../godot/assets/font.ttf font.ttf; cp "$W/index.apple-touch-icon.png" media/touch.png
ff() { ffmpeg -loglevel error -y "$@"; }
# Bars into the trailer, one bar is 60 / 176 * 4 seconds. The crop leaves its captions out.
while read -r name bar left; do
  ff -ss "$(echo "$bar * 1.36364" | bc -l)" -i "$T" -frames:v 1 -vf "crop=iw*0.82:ih*0.82:iw*${left:-0.09}:0,scale=960:-2" -q:v 3 "media/$name.jpg" < /dev/null
done <<END
rumble 3.3
crumble 4.5
spin 5.1
snacks 7.2
lights 8.5 0.18
alarm 10.8
soda 13.1
pie 14.05
paint 16.5
doughnut 17.6
END
ff -sseof -2.2 -i "$T" -frames:v 1 -vf "scale=1280:-2,crop=1200:630,format=yuvj420p" -q:v 3 media/og.jpg
ff -t 27 -i "$T" -an -vf "crop=iw*0.82:ih*0.82:iw*0.09:0,scale=1280:-2" -c:v libx264 -preset slow -crf 27 -pix_fmt yuv420p -movflags +faststart media/hero.mp4
ff -i media/hero.mp4 -frames:v 1 -vf format=yuvj420p -q:v 3 media/hero.jpg
ff -i "$T" -c:v libx264 -preset medium -crf 25 -maxrate 6M -bufsize 12M -pix_fmt yuv420p -c:a copy -movflags +faststart media/trailer.mp4
cp "$G" media/guide.mp4
ff -ss 16 -i "$G" -frames:v 1 -vf format=yuvj420p -q:v 3 media/guide.jpg # Biscuit, mid sentence
rm -rf play; mkdir play; cp "$W"/index.* play/; gzip -9 play/index.wasm; rm -f play/*.import
find . -size +24M | grep . && { echo "too big for Cloudflare"; exit 1; }
du -sh media play
